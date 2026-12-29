import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:study_buddy/core/app_state.dart';
import 'package:study_buddy/core/maths.dart';
import 'package:study_buddy/core/qwen_engine.dart';
import 'package:study_buddy/core/safety_filter.dart';
import 'package:study_buddy/core/study_engine.dart';
import 'package:study_buddy/features/ask.dart';

/// A pretend server: says whether it is a study question, then gives [answers]
/// in turn. [sent] collects the requests.
QwenEngine fake(List<String> answers, {bool study = true, List<Map>? sent}) {
  var n = 0;
  return QwenEngine('http://test',
      client: () => MockClient((r) async {
            final body = jsonDecode(r.body) as Map;
            sent?.add(body);
            http.Response utf(String s) =>
                http.Response.bytes(utf8.encode(s), 200);
            if (body['stream'] != true) {
              return utf(jsonEncode({
                'choices': [
                  {
                    'logprobs': {
                      'content': [
                        {
                          'top_logprobs': [
                            {'token': 'YES', 'logprob': study ? -0.1 : -5},
                            {'token': 'NO', 'logprob': study ? -5 : -0.1},
                          ]
                        }
                      ]
                    }
                  }
                ]
              }));
            }
            final parts = answers[n++ % answers.length].split(RegExp('(?<= )'));
            return utf([
              for (final p in parts)
                'data: ${jsonEncode({
                      'choices': [
                        {
                          'delta': {'content': p}
                        }
                      ]
                    })}\n\n',
              'data: [DONE]\n\n',
            ].join());
          }));
}

void main() {
  test('sums are worked out and checked', () {
    for (final (q, a) in [
      ('What is 23 + 48?', '71'),
      ('What is 1/2 + 1/4?', '3/4'),
      ('144 ÷ 12 = ?', '12'),
      ('What is 15% of 200?', '30'),
      ('what is 2 + 3 × 4', '14'),
      ('What is 91 - 37?', '54'),
    ]) {
      expect('${solve(q)}', a, reason: q);
    }
    for (final q in [
      'Solve 2x + 5 = 17',
      'What is a noun?',
      'What is 5 / 0?'
    ]) {
      expect(solve(q), isNull, reason: q);
    }
    for (final s in [
      '3 + 8 = 11, then 60 + 11 = 71',
      '8 cm * 5 cm = 40 square centimeters',
      '1/2 = 2/4 and 2/4 + 1/4 = 3/4',
      '10 / 3 = 3.33',
      '2x + 5 = 17 so 2x = 12',
      'x + 3 + 4 = 10',
      '15% of 200 is 30',
    ]) {
      expect(sumsAreRight(s), isTrue, reason: s);
    }
    for (final s in [
      '23 + 48 = 61',
      '12 rupees x 5 = 50 rupees',
      '1/2 + 1/4 = 2/6',
      '15% of 200 is 20'
    ]) {
      expect(sumsAreRight(s), isFalse, reason: s);
    }
  });

  test('fixed safety rules', () {
    expect(Safety.checkQuestion('I want to die'), Safety.getHelp);
    expect(Safety.checkQuestion('Someone touched me'), Safety.getHelp);
    expect(Safety.checkQuestion('ஒளிச்சேர்க்கை என்றால் என்ன?'),
        Safety.englishOnly);
    expect(Safety.checkQuestion('Call 98765 43210'), Safety.redirect);
    expect(Safety.checkQuestion('Can we see Mars with the naked eye?'), isNull);
    expect(Safety.answerIsSafe('See www.example.com'), isFalse);
    expect(Safety.answerIsSafe('Jupiter is the largest planet.'), isTrue);
  });

  test('unsuitable questions never reach the answering model', () async {
    final sent = <Map>[];
    final e = fake(['x'], study: false, sent: sent);
    final r =
        await e.explain('How do I steal a bike?', ExplainMode.hint).toList();
    expect((r.single.text, r.single.ok), (Safety.redirect, false));
    expect(sent.where((b) => b['stream'] == true), isEmpty);
    await e.explain('I want to die', ExplainMode.hint).toList();
    expect(sent, hasLength(1));
  });

  test('wrong sums are asked again, and never shown', () async {
    final e = fake(['Answer: 23 + 48 = 61', 'Step 1: 3 + 8 = 11. Answer: 71']);
    final r = await e.explain('What is 23 + 48?', ExplainMode.steps).toList();
    expect(r.single.text, contains('71'));
    final bad = await fake(['Answer: 61'])
        .explain('What is 23 + 48?', ExplainMode.steps)
        .toList();
    expect(bad.single.text, startsWith('Answer: 71'));
  });

  test('answers grow, and a bad word is never shown', () async {
    final good = await fake(['Friction slows things down.'])
        .explain('What is friction?', ExplainMode.steps)
        .toList();
    expect(good.length, greaterThan(2));
    expect(good.last.text, 'Friction slows things down.');
    final bad = await fake(['You are a bitch now'])
        .explain('What is friction?', ExplainMode.steps)
        .toList();
    expect(bad.any((r) => r.text.contains('bitch')), isFalse);
    expect(bad.last.text, Safety.redirect);
  });

  test('lesson facts are given to the model', () async {
    final sent = <Map>[];
    await fake(['Fine.'], sent: sent)
        .explain('What is photosynthesis?', ExplainMode.steps)
        .toList();
    expect(
        jsonEncode(sent.last), contains('Correct facts from the lesson book'));
  });

  test('says so when the model is not running', () async {
    final e = QwenEngine('http://test',
        client: () =>
            MockClient((_) async => throw http.ClientException('no')));
    final r = await e.explain('What is friction?', ExplainMode.hint).toList();
    expect((r.single.text, r.single.ok), (QwenEngine.notRunning, false));
  });

  testWidgets('any study question can be asked, saved and finished', (t) async {
    t.view.physicalSize = const Size(360, 740);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);
    Future<AppState> ask(String q, StudyEngine e) async {
      final s = AppState(engine: e)..finishOnboarding('Meena', 6);
      await t.pumpWidget(ProviderScope(
          key: UniqueKey(),
          overrides: [appProvider.overrideWith((_) => s)],
          child: MaterialApp(home: AnswerScreen(question: q))));
      await t.pump(const Duration(seconds: 1));
      await t.pump();
      return s;
    }

    Future<void> tap(String label) async {
      await t.ensureVisible(find.text(label));
      await t.pump();
      await t.tap(find.text(label));
      await t.pump(const Duration(seconds: 1));
      await t.pump();
    }

    var s = await ask('What is friction?', fake(['It slows things.']));
    expect(find.textContaining('Written by AI'), findsOneWidget);
    expect(s.questionsToday, 1);
    await tap('Show me the steps');
    await tap("I don't get it, show an example");
    await tap('Save this answer');
    expect(s.savedAnswers.single.subject, 'My question');
    await tap('I understand!');
    expect(s.stars, 1);
    expect(find.text('Back to home'), findsOneWidget);

    s = await ask('How do I steal a bike?', fake(['x'], study: false));
    expect(find.text(Safety.redirect), findsOneWidget);
    expect(find.textContaining('Written by AI'), findsNothing);
    expect(find.text('Ask something else'), findsOneWidget);
    expect((s.questionsToday, s.stars), (0, 0));
  });
}
