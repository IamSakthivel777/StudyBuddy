import 'dart:math';

import 'package:drift/drift.dart' show driftRuntimeOptions;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:study_buddy/core/app_state.dart';
import 'package:study_buddy/core/database.dart';
import 'package:study_buddy/core/general_knowledge.dart';
import 'package:study_buddy/core/kural.dart';

void main() {
  driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;

  test('one star a day, separate for each child, and saved', () async {
    var today = DateTime(2026, 12, 27, 9);
    final db = AppDatabase(NativeDatabase.memory());
    addTearDown(db.close);
    var s = AppState(db: db, clock: () => today);
    await s.load();
    s.addChild('Meena', 6);
    final meena = s.childId!;
    final right = s.dailyQuestion.answer;
    s
      ..answerDaily(right)
      ..answerDaily((right + 1) % 4); // a second try changes nothing
    expect((s.stars, s.dailyPick), (1, right));

    s.addChild('Arun', 3);
    expect((s.stars, s.dailyPick), (0, null));
    s.answerDaily((right + 1) % 4);
    expect((s.stars, s.dailyPick), (0, (right + 1) % 4));

    await db.loadChildren();
    s = AppState(db: db, clock: () => today);
    await s.load();
    s.switchChild(meena);
    expect((s.stars, s.dailyPick), (1, right));

    final kural = s.dailyKural.number;
    final question = s.dailyQuestion.text;
    today = DateTime(2026, 12, 28, 0, 5);
    expect(s.dailyPick, isNull);
    expect(s.dailyKural.number, isNot(kural));
    expect(s.dailyQuestion.text, isNot(question));
  });

  test('nothing repeats until all have been shown', () {
    var day = DateTime(2026, 12, 27);
    final s = AppState(clock: () => day);
    final k = <int>{}, q = <String>{};
    for (var i = 0; i < 66; i++) {
      k.add(s.dailyKural.number);
      if (i < generalKnowledgeCount) q.add(s.dailyQuestion.text);
      day = DateTime(day.year, day.month, day.day + 1);
    }
    expect(k, hasLength(kurals.length));
    expect(q, hasLength(generalKnowledgeCount));
  });

  test('every question has four different options', () {
    for (final q in generalKnowledgeQuiz(generalKnowledgeCount, Random(1))) {
      expect(q.options.toSet(), hasLength(4), reason: q.text);
    }
  });
}
