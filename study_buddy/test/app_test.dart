import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:study_buddy/app.dart';
import 'package:study_buddy/core/app_state.dart';
import 'package:study_buddy/core/extras.dart';
import 'package:study_buddy/core/photo.dart';
import 'package:study_buddy/core/study_engine.dart';
import 'package:study_buddy/core/topics.dart';

Future<void> tapText(WidgetTester t, String label) async {
  final f = find.text(label);
  await t.ensureVisible(f);
  await t.pump();
  await t.tap(f);
  await t.pump();
  await t.pump(const Duration(milliseconds: 500));
}

/// Lets a sample answer finish "writing".
Future<void> finishAnswer(WidgetTester t) async {
  for (var i = 0; i < 100; i++) {
    await t.pump(const Duration(milliseconds: 100));
  }
}

Future<void> start(WidgetTester t, {double textScale = 1}) async {
  t.view.physicalSize = const Size(360, 740);
  t.view.devicePixelRatio = 1;
  t.platformDispatcher.textScaleFactorTestValue = textScale;
  addTearDown(t.view.reset);
  addTearDown(t.platformDispatcher.clearTextScaleFactorTestValue);
  await t.pumpWidget(ProviderScope(overrides: [
    photoProvider.overrideWithValue(() async => [topics.first.question]),
  ], child: const StudyBuddyApp()));
  for (var i = 0; i < 26; i++) {
    await t.pump(const Duration(milliseconds: 100)); // opening animation
  }
  await tapText(t, "Let's start");
  await t.enterText(find.byType(TextField), 'Meena');
  await tapText(t, 'Open Study Buddy');
  expect(find.textContaining('Hello, Meena!'), findsOneWidget);
}

void main() {
  setUpAll(() async {
    // Real font, so that text overflow is measured properly.
    final font = FontLoader('BalooThambi2')
      ..addFont(rootBundle.load('assets/fonts/BalooThambi2.ttf'));
    await font.load();
  });

  for (final scale in [1.0, 1.5]) {
    testWidgets('photo to answer to quiz to home, text x$scale', (t) async {
      await start(t, textScale: scale);
      await tapText(t, 'Take a photo');
      await tapText(t, 'Open the camera');
      await tapText(t, 'Ask AI');
      await finishAnswer(t);
      expect(find.text('Answer'), findsOneWidget);
      expect(find.textContaining('Answer:'), findsNothing);
      await tapText(t, 'Show me the steps');
      await finishAnswer(t);
      expect(find.textContaining('Answer:'), findsOneWidget);
      await tapText(t, 'Save this answer');
      expect(find.text('Answer saved'), findsOneWidget);
      await tapText(t, 'I understand!');
      await tapText(t, 'Save the key words as cards');
      await tapText(t, 'Play a quiz on this');
      final quiz = topics.first.quiz;
      for (var i = 0; i < quiz.length; i++) {
        await tapText(t, quiz[i].options[quiz[i].answer]);
        await tapText(t, i < 4 ? 'Next question' : 'See my stars');
      }
      expect(find.text('5 out of 5'), findsOneWidget);
      await tapText(t, 'Back to home');
      expect(find.text('6'), findsOneWidget); // 1 understood + 5 quiz stars
      expect(find.text('3 to review'), findsOneWidget);
      expect(find.textContaining('1 of 5 questions'), findsOneWidget);
      expect(find.text('2/6'), findsOneWidget); // first question, quiz star
      await tapText(t, 'My notes');
      await tapText(t, topics.first.question);
      expect(find.textContaining('Answer:'), findsOneWidget);
    });
  }

  testWidgets('cards flip, come back when not known, and finish', (t) async {
    await start(t);
    await tapText(t, 'Cards');
    await tapText(t, 'Add Nouns');
    for (final reply in ['Not yet', 'I knew it', 'I knew it', 'I knew it']) {
      await t.tap(find.byKey(const Key('flashcard')));
      await t.pump();
      await t.pump(const Duration(milliseconds: 400));
      await tapText(t, reply);
    }
    expect(find.textContaining('All done for today'), findsOneWidget);
  });

  testWidgets('parent PIN is set, checked, and data can be deleted', (t) async {
    await start(t);
    Future<void> pin(String p) async {
      for (final d in p.split('')) {
        await tapText(t, d);
      }
    }

    await t.tap(find.byTooltip('Parents'));
    await t.pump();
    await t.pump(const Duration(milliseconds: 500));
    await pin('1234');
    await pin('1234');
    expect(find.text('Progress: Meena'), findsOneWidget);
    await t.pageBack();
    await t.pump();
    await t.pump(const Duration(milliseconds: 500));
    await t.tap(find.byTooltip('Parents'));
    await t.pump();
    await t.pump(const Duration(milliseconds: 500));
    await pin('9999');
    expect(find.textContaining('not right'), findsOneWidget);
    await pin('1234');
    await t.scrollUntilVisible(find.text('Delete all data'), 200,
        scrollable: find.byType(Scrollable).first);
    await tapText(t, 'Delete all data');
    await tapText(t, 'Delete');
    await t.pump(const Duration(milliseconds: 500));
    expect(find.text("Let's start"), findsOneWidget);
  });

  testWidgets('new home features open and work, large text', (t) async {
    await start(t, textScale: 1.5);
    Future<void> back() async {
      await t.pageBack();
      await t.pump();
      await t.pump(const Duration(milliseconds: 500));
    }

    await tapText(t, 'Kural and GK for today');
    await tapText(t, 'Save to My notes');
    expect(find.text('Saved in My notes'), findsOneWidget);
    await tapText(t, 'See all kurals');
    expect(find.text('Kural 1'), findsOneWidget);
    // Scrolls through every kural: an overflow would fail the test.
    await t.scrollUntilVisible(find.text('Kural 1031'), 600,
        maxScrolls: 200, scrollable: find.byType(Scrollable).last);
    await back();
    await back();
    await tapText(t, 'Badges');
    expect(find.textContaining('0 of 6 badges'), findsOneWidget);
    await back();
    await tapText(t, 'My exams');
    await tapText(t, 'Science');
    await tapText(t, 'OK');
    expect(find.text('7 days to go'), findsOneWidget);
    await back();
    expect(find.text('Science exam'), findsOneWidget);
    await tapText(t, 'Times tables');
    await tapText(t, '7');
    for (var i = 0; i < 10; i++) {
      final sum = t
          .widgetList<Text>(find.textContaining('= ?'))
          .single
          .data!
          .split(RegExp('[ ×=?]+'));
      await tapText(t, '${int.parse(sum[0]) * int.parse(sum[1])}');
      await tapText(t, i < 9 ? 'Next question' : 'See my stars');
    }
    expect(find.text('10 out of 10'), findsOneWidget);
    await tapText(t, 'Back to home');
    expect(find.text('1/6'), findsOneWidget);
  });

  test('times table questions always have four different options', () {
    for (var n = 2; n <= 13; n++) {
      for (final q in tableQuiz(n)) {
        expect(q.options.toSet().length, 4);
        final p = q.text.split(RegExp('[ ×=?]+'));
        expect(q.options[q.answer], '${int.parse(p[0]) * int.parse(p[1])}');
      }
    }
  });

  test('daily goal resets each day and past exams drop off', () {
    var today = DateTime(2026, 3, 1, 9);
    final s = AppState(clock: () => today);
    s.logQuestion(topics.first);
    s.addExam('Maths', DateTime(2026, 3, 2));
    expect(s.questionsToday, 1);
    expect(s.daysLeftText(s.upcomingExams.single), 'Tomorrow');
    today = DateTime(2026, 3, 3);
    expect(s.questionsToday, 0);
    expect(s.upcomingExams, isEmpty);
  });

  test('unknown questions are not given a sample answer', () {
    const e = DemoEngine();
    expect(e.topicFor('What is the price of rice?'), isNull);
    expect(e.topicFor('What are nouns?')?.title, 'Nouns');
    expect(e.topicFor('What is 1/2 + 1/4?')?.title, 'Adding fractions');
  });

  test('streak counts days in a row; weak topics follow the spec', () {
    var today = DateTime(2026, 3, 1);
    final s = AppState(clock: () => today);
    s.logQuestion(topics.first);
    today = DateTime(2026, 3, 2);
    s.logQuestion(topics.first);
    expect(s.streak, 2);
    today = DateTime(2026, 3, 4);
    expect(s.streak, 0);
    final q = topics.first.quiz;
    s.logQuiz('x', [(q[0], true), (q[1], false)]);
    expect(s.weakTopics, ['Photosynthesis']);
  });

  test('every quiz question has a valid answer', () {
    for (final q in topics.expand((t) => t.quiz)) {
      expect(q.options.toSet().length, 4);
      expect(q.answer, inInclusiveRange(0, 3));
    }
  });
}
