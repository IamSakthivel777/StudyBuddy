import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:study_buddy/config/theme.dart';
import 'package:study_buddy/core/app_state.dart';
import 'package:study_buddy/core/general_knowledge.dart';
import 'package:study_buddy/core/maths.dart';
import 'package:study_buddy/core/photo.dart';
import 'package:study_buddy/core/study_engine.dart';
import 'package:study_buddy/core/topics.dart';
import 'package:study_buddy/core/voice.dart';
import 'package:study_buddy/features/home.dart';

class FakeEars implements Ears {
  late ValueChanged<String> words, done;
  late ValueChanged<HearProblem> problem;
  int times = 0;
  bool? online;
  @override
  Future<void> listen(
      {required bool allowOnline,
      required ValueChanged<String> onWords,
      required ValueChanged<String> onDone,
      required ValueChanged<HearProblem> onProblem}) async {
    times++;
    online = allowOnline;
    words = onWords;
    done = onDone;
    problem = onProblem;
  }

  @override
  Future<void> finish() async => done('When is Independence Day?');
  @override
  Future<void> cancel() async {}
  @override
  Future<bool> getPack() async => true;
}

class FakeMouth implements Mouth {
  final said = <String>[];
  int stops = 0;
  @override
  final ValueNotifier<bool> speaking = ValueNotifier(false);
  @override
  Future<void> say(String s) async {
    said.add(s);
    speaking.value = true;
  }

  @override
  Future<void> stop() async {
    stops++;
    speaking.value = false;
  }
}

/// Answers after [wait], in two parts.
class SlowEngine implements StudyEngine {
  int warm = 0;
  @override
  bool get isAi => true;
  @override
  Topic? topicFor(String q) => null;
  @override
  Future<void> warmUp(int c) async => warm++;
  @override
  Stream<Reply> explain(String q, ExplainMode m,
      {int classLevel = 6, String? previous}) async* {
    await Future<void>.delayed(const Duration(seconds: 8));
    yield const Reply('It is on 15 August.');
    yield const Reply('It is on 15 August. India became free in 1947.');
  }
}

void main() {
  setUpAll(() => (FontLoader('BalooThambi2')
        ..addFont(rootBundle.load('assets/fonts/BalooThambi2.ttf')))
      .load());

  late FakeEars ears;
  late FakeMouth mouth;
  late SlowEngine engine;
  late AppState state;

  Future<void> home(WidgetTester t,
      {double scale = 1, ReadPhoto? photo}) async {
    t.view.physicalSize = const Size(360, 740);
    t.view.devicePixelRatio = 1;
    t.platformDispatcher.textScaleFactorTestValue = scale;
    addTearDown(t.view.reset);
    addTearDown(t.platformDispatcher.clearTextScaleFactorTestValue);
    ears = FakeEars();
    mouth = FakeMouth();
    engine = SlowEngine();
    state = AppState(engine: engine)..finishOnboarding('Meena', 6);
    await t.pumpWidget(ProviderScope(overrides: [
      appProvider.overrideWith((_) => state),
      earsProvider.overrideWithValue(ears),
      mouthProvider.overrideWithValue(mouth),
      if (photo != null) photoProvider.overrideWithValue(photo),
    ], child: MaterialApp(theme: buildTheme(), home: const HomeScreen())));
  }

  Future<void> settle(WidgetTester t) async {
    await t.pump();
    await t.pump(const Duration(milliseconds: 600));
  }

  Future<void> tap(WidgetTester t, Finder f) async {
    await t.ensureVisible(f);
    await t.pump();
    await t.tap(f);
    await settle(t);
  }

  for (final scale in [1.0, 1.5]) {
    testWidgets('ask by voice, wait, hear the answer, ask again x$scale',
        (t) async {
      await home(t, scale: scale);
      await tap(t, find.text('Ask AI by voice'));
      expect((ears.times, ears.online, engine.warm), (1, false, 1));
      ears.words('when is');
      await t.pump();
      expect(find.text('when is'), findsOneWidget);
      await tap(t, find.byKey(const Key('mic'))); // finished talking
      expect(find.text('When is Independence Day?'), findsWidgets);
      expect(find.text('Reading your question...'), findsOneWidget);
      await t.pump(const Duration(seconds: 3));
      await t.pump(const Duration(seconds: 3));
      await t.pump(const Duration(milliseconds: 400));
      expect(find.text('Did you know?'), findsOneWidget);
      await t.pump(const Duration(seconds: 3));
      await t.pump();
      expect(find.text('Did you know?'), findsNothing);
      expect(mouth.said, ['It is on 15 August.', 'India became free in 1947.']);
      expect(find.text('Answer'), findsOneWidget);
      await tap(t, find.byTooltip('Stop reading'));
      expect(mouth.speaking.value, isFalse);
      await tap(t, find.text('Ask another question'));
      expect(ears.times, 2);
      expect(find.textContaining("I'm listening"), findsOneWidget);
    });
  }

  testWidgets('every voice problem says what to do', (t) async {
    await home(t);
    await tap(t, find.text('Ask AI by voice'));
    for (final (p, words) in [
      (HearProblem.heardNothing, 'did not hear'),
      (HearProblem.noMic, 'allow it'),
      (HearProblem.noOffline, 'Ask a parent'),
      (HearProblem.failed, 'try again'),
      (HearProblem.noPack, 'voice pack before'),
    ]) {
      ears.problem(p);
      await settle(t);
      expect(find.textContaining(words), findsOneWidget, reason: '$p');
      expect(find.text('Type it instead'), findsOneWidget);
    }
    await tap(t, find.text('Get the voice pack'));
    expect(find.textContaining('few minutes'), findsOneWidget);
  });

  testWidgets('photo: choose the question, or see what went wrong', (t) async {
    var answer = Future<List<String>?>.value(const []);
    await home(t, photo: () => answer);
    await tap(t, find.text('Take a photo'));
    await tap(t, find.text('Open the camera'));
    expect(find.textContaining('could not read'), findsOneWidget);
    answer = Future.value(null); // came back without a photo
    await tap(t, find.text('Open the camera'));
    expect(find.textContaining('one printed question'), findsOneWidget);
    answer = Future.value(['1. What is rain?', '2. What is wind?']);
    await tap(t, find.text('Open the camera'));
    await tap(t, find.text('2. What is wind?'));
    expect(find.text('Check the question'), findsOneWidget);
    expect(find.text('2. What is wind?'), findsWidgets);
  });

  test('a reader does not repeat itself, and starts again on a new answer', () {
    final m = FakeMouth();
    final r = Reader(m)
      ..update('Pi is 3.14', finished: false)
      ..update('Pi is 3.14 or so. It is', finished: false)
      ..update('Pi is 3.14 or so. It is\nround', finished: true);
    expect(m.said, ['Pi is 3.14 or so.', 'It is', 'round']);
    r.update('Sorry.', finished: true);
    expect((m.stops, m.said.last), (1, 'Sorry.'));
    expect(Reader.spoken('Step 1: 3 + 8 = 11'), 'Step 1: 3 plus 8 equals 11');
    expect(Reader.spoken('1/2 × 4 - 1'), '1 over 2 times 4 minus 1');
  });

  test('facts are found, and sums are told apart', () {
    expect(
        factsAbout('independence day for india').first, contains('15 August'));
    expect(factsAbout('What is friction?'), isEmpty);
    expect(looksLikeSum('Solve 2x + 5 = 17'), isTrue);
    expect(looksLikeSum('What happened in 1947?'), isFalse);
    expect(firstMode('Correct this: She go'), ExplainMode.steps);
  });
}
