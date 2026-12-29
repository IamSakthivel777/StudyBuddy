import 'dart:convert';
import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:study_buddy/config/theme.dart';
import 'package:study_buddy/core/app_state.dart';
import 'package:study_buddy/core/export_notes.dart';
import 'package:study_buddy/core/game_data.dart';
import 'package:study_buddy/features/home.dart';

final saved = <(String, Uint8List)>[];

Future<AppState> home(WidgetTester t, {double scale = 1}) async {
  t.view.physicalSize = const Size(360, 740);
  t.view.devicePixelRatio = 1;
  t.platformDispatcher.textScaleFactorTestValue = scale;
  addTearDown(t.view.reset);
  addTearDown(t.platformDispatcher.clearTextScaleFactorTestValue);
  final s = AppState()..finishOnboarding('Meena', 6);
  await t.pumpWidget(ProviderScope(overrides: [
    appProvider.overrideWith((_) => s),
    saveFileProvider.overrideWithValue((name, bytes, _) async {
      saved.add((name, bytes));
      return true;
    }),
  ], child: MaterialApp(theme: buildTheme(), home: const HomeScreen())));
  return s;
}

Future<void> settle(WidgetTester t) async {
  await t.pump();
  await t.pump(const Duration(milliseconds: 500));
}

Future<void> tap(WidgetTester t, Finder f) async {
  await t.ensureVisible(f);
  await t.pump();
  await t.tap(f);
  await settle(t);
}

void main() {
  setUpAll(() => (FontLoader('BalooThambi2')
        ..addFont(rootBundle.load('assets/fonts/BalooThambi2.ttf')))
      .load());

  for (final scale in [1.0, 1.5]) {
    testWidgets('memory match can be won, text x$scale', (t) async {
      final s = await home(t, scale: scale);
      for (final l in ['Games', 'Memory match', 'State capitals']) {
        await tap(t, find.text(l));
      }
      final match = {
        for (final (a, b) in memorySets['State capitals']!) ...{a: b, b: a}
      };
      // Look at every card once, then turn the pairs.
      final seen = <String, int>{};
      String label(int i) => t
          .widget<Text>(find.descendant(
              of: find.byKey(Key('memory-$i')), matching: find.byType(Text)))
          .data!
          .replaceAll('\n', ' ');
      for (var i = 0; i < 12; i++) {
        await t.ensureVisible(find.byKey(Key('memory-$i')));
        await t.tap(find.byKey(Key('memory-$i')));
        await t.pump();
        seen[label(i)] = i;
        await t.pump(const Duration(seconds: 2));
      }
      for (final e in seen.entries) {
        if (find.textContaining('All pairs').evaluate().isNotEmpty) break;
        final other = seen[match[e.key]]!;
        if (other < e.value) continue;
        await t.ensureVisible(find.byKey(Key('memory-${e.value}')));
        await t.tap(find.byKey(Key('memory-${e.value}')));
        await t.pump();
        if (find.byKey(Key('memory-$other')).evaluate().isEmpty) break;
        await t.tap(find.byKey(Key('memory-$other')));
        await t.pump(const Duration(seconds: 2));
      }
      expect(find.textContaining('All pairs found'), findsOneWidget);
      expect(s.stars, greaterThan(0));
    });

    testWidgets('word scramble, text x$scale', (t) async {
      final s = await home(t, scale: scale);
      await tap(t, find.text('Games'));
      await tap(t, find.text('Word scramble'));
      for (var round = 0; round < 5; round++) {
        final clue = t.widget<Text>(find.textContaining('Clue: ')).data!;
        final word = scrambleWords.firstWhere((w) => clue.endsWith(w.$2)).$1;
        final used = <int>{};
        for (final l in word.split('')) {
          final i = [for (var i = 0; i < word.length; i++) i].firstWhere((i) =>
              !used.contains(i) &&
              find
                  .descendant(
                      of: find.byKey(Key('letter-$i')), matching: find.text(l))
                  .evaluate()
                  .isNotEmpty);
          used.add(i);
          await t.ensureVisible(find.byKey(Key('letter-$i')));
          await t.tap(find.byKey(Key('letter-$i')));
          await t.pump();
        }
        await tap(t, find.text('Next'));
      }
      expect(find.text('5 of 5 words!'), findsOneWidget);
      expect((s.stars, s.gameBest['Word scramble']), (3, 5));
    });

    testWidgets('sort it, by dragging and tapping, text x$scale', (t) async {
      final s = await home(t, scale: scale);
      for (final l in ['Games', 'Sort it', 'Solid, liquid or gas?']) {
        await tap(t, find.text(l));
      }
      final boxes = sortSets['Solid, liquid or gas?']!;
      for (var i = 0; i < 9; i++) {
        final word =
            t.widget<Draggable<String>>(find.byType(Draggable<String>)).data!;
        final box = boxes.entries.firstWhere((e) => e.value.contains(word)).key;
        if (i == 0 && scale == 1) {
          final from = t.getCenter(find.byType(Draggable<String>));
          await t.dragFrom(from, t.getCenter(find.text(box)) - from);
          await settle(t);
        } else {
          await tap(t, find.text(box));
        }
      }
      expect(find.text('9 of 9 right!'), findsOneWidget);
      expect(s.stars, 3);
    });

    testWidgets('speed sums stops after a minute, text x$scale', (t) async {
      final s = await home(t, scale: scale);
      for (final l in ['Games', 'Speed sums', 'Start']) {
        await tap(t, find.text(l));
      }
      await t.tap(find.byType(OutlinedButton).first);
      for (var i = 0; i < 61; i++) {
        await t.pump(const Duration(seconds: 1));
      }
      expect(find.textContaining('sums right!'), findsOneWidget);
      expect(s.gameBest['Speed sums'], isNotNull);
    });
  }

  testWidgets('games list shows the best score', (t) async {
    final s = await home(t);
    s.logGame('Speed sums', 3, score: 14);
    await t.pump();
    await tap(t, find.text('Games'));
    expect(find.text('Your best: 14'), findsOneWidget);
    expect(find.text('True or false'), findsOneWidget);
  });

  testWidgets('write a note, download it, and change child', (t) async {
    final s = await home(t);
    await tap(t, find.text('My notes'));
    await tap(t, find.text('Write a note'));
    await t.enterText(find.byKey(const Key('note-title')), 'Rivers');
    await t.enterText(find.byKey(const Key('note-text')), 'Kaveri');
    await t.pump();
    await tap(t, find.text('Save note'));
    await tap(t, find.text('Download all notes'));
    await tap(t, find.text('Text file (.md), to edit'));
    expect(saved.last.$1, 'study-buddy-all-notes.md');
    expect(utf8.decode(saved.last.$2), contains('## Rivers'));
    expect(find.text('Your file is saved.'), findsOneWidget);
    await t.pump(const Duration(seconds: 5)); // message goes away
    await settle(t);
    await t.pageBack();
    await settle(t);
    await t.tap(find.byTooltip('Change child'));
    await settle(t);
    await tap(t, find.text('Add another child'));
    await t.enterText(find.byType(TextField), 'Arun');
    await t.pump();
    await tap(t, find.text('Start studying'));
    expect(find.textContaining('Hello, Arun!'), findsOneWidget);
    expect(s.savedAnswers, isEmpty);
  });

  test('sums have four different choices and a right answer', () {
    final r = Random(1);
    for (var c = 1; c <= 8; c++) {
      for (var i = 0; i < 300; i++) {
        final q = speedSum(c, r);
        expect(q.options.toSet(), hasLength(4));
        final [a, op, b] = q.text.split(' ');
        final (x, y) = (int.parse(a), int.parse(b));
        final right = op == '+' ? x + y : (op == '×' ? x * y : x - y);
        expect(q.options[q.answer], '$right');
        expect(right, greaterThanOrEqualTo(0));
      }
    }
  });

  test('no word is in two boxes, and set pairs are unique', () {
    for (final s in sortSets.values) {
      final all = s.values.expand((v) => v).toList();
      expect(all.toSet(), hasLength(all.length));
    }
    for (final s in memorySets.values) {
      expect(s.expand((p) => [p.$1, p.$2]).toSet(), hasLength(s.length * 2));
    }
  });
}
