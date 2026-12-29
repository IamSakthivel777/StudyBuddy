import 'dart:io';

import 'package:crypto/crypto.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:study_buddy/core/app_state.dart';
import 'package:study_buddy/core/brain.dart';
import 'package:study_buddy/core/qwen_engine.dart';
import 'package:study_buddy/core/study_engine.dart';
import 'package:study_buddy/features/onboarding.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  final data = List.generate(5000, (i) => i % 251);
  late Directory dir;
  setUp(() => dir = Directory.systemTemp.createTempSync('brain'));
  tearDown(() => dir.deleteSync(recursive: true));

  Brain brain(Future<http.StreamedResponse> Function(http.BaseRequest) answer,
          {String? sha}) =>
      Brain(dir.path,
          size: data.length,
          sha: sha ?? '${sha256.convert(data)}',
          source: 'http://test/model',
          client: () => MockClient.streaming((r, _) => answer(r)));

  test('download stops, carries on, and is checked', () async {
    final ranges = <String?>[];
    final b = brain((r) async {
      ranges.add(r.headers['Range']);
      return ranges.length == 1
          ? http.StreamedResponse(Stream.value(data.sublist(0, 2000)), 200)
          : http.StreamedResponse(Stream.value(data.sublist(2000)), 206);
    });
    await b.download();
    expect((b.state, b.error != null), (BrainState.missing, true));
    await b.download();
    expect(ranges, [null, 'bytes=2000-']);
    expect((b.state, b.error), (BrainState.ready, null));
    // Found again when the app is next opened.
    expect(brain((_) => throw StateError('no')).state, BrainState.ready);
    await b.remove();
    expect(b.state, BrainState.missing);
    expect(dir.listSync(), isEmpty);
  });

  test('a wrong file is thrown away', () async {
    final b = brain((_) async => http.StreamedResponse(Stream.value(data), 200),
        sha: 'other');
    await b.download();
    expect(b.state, BrainState.missing);
    expect(dir.listSync(), isEmpty);
  });

  test('says how to get the AI when it is not there', () async {
    final b = brain((_) => throw StateError('no'));
    final e = QwenEngine.onPhone(b.connect, () => b.key);
    final r = await e.explain('What is friction?', ExplainMode.hint).toList();
    expect(r.single.ok, isFalse);
    expect(r.single.text, contains('Ask a parent'));
  });

  testWidgets('first start offers the download, or later', (t) async {
    final s = AppState();
    await t.pumpWidget(ProviderScope(overrides: [
      appProvider.overrideWith((_) => s),
      brainProvider.overrideWith((_) => brain((_) => throw StateError('no'))),
    ], child: const MaterialApp(home: OnboardingScreen())));
    await t.tap(find.text("Let's start"));
    await t.pump();
    await t.tap(find.text('Next'));
    await t.pump();
    expect(find.text('Download the AI'), findsOneWidget);
    await t.tap(find.text('Do this later'));
    expect(s.onboarded, isTrue);
  });
}
