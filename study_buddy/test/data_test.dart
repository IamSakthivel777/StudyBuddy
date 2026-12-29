import 'dart:convert';
import 'dart:io';

import 'package:drift/drift.dart' show driftRuntimeOptions;
import 'package:drift/native.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:study_buddy/core/app_state.dart';
import 'package:study_buddy/core/database.dart';
import 'package:study_buddy/core/export_notes.dart';
import 'package:study_buddy/core/topics.dart';

void main() {
  driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;

  test('each child has separate data, and it survives a restart', () async {
    final dir = Directory.systemTemp.createTempSync('sb');
    addTearDown(() => dir.deleteSync(recursive: true));
    AppDatabase connect() =>
        AppDatabase(NativeDatabase(File('${dir.path}/t.db')));

    var db = connect();
    var s = AppState(db: db);
    await s.load();
    expect(s.onboarded, isFalse);
    s
      ..finishOnboarding("Meena O'Neil", 6)
      ..setPin('1234')
      ..logQuestion(topics.first)
      ..logConfused(topics.first)
      ..saveAnswer('தலைப்பு', 'குறிப்பு', 'My note')
      ..saveCards(topics.first)
      ..reviewCard(s.cards.first, known: true)
      ..addExam('Maths', DateTime.now().add(const Duration(days: 3)))
      ..logGame('Speed sums', 2, score: 9)
      ..logQuiz('x', [(topics.first.quiz.first, true)]);
    final meena = s.childId!;
    s
      ..addChild('Arun', 3)
      ..logGame('Speed sums', 1, score: 4);
    expect((s.name, s.classLevel, s.stars), ('Arun', 3, 1));
    expect(s.savedAnswers, isEmpty);
    await db.loadChildren(); // waits for earlier writes
    await db.close();

    db = connect();
    s = AppState(db: db);
    await s.load();
    expect(s.children, hasLength(2));
    expect((s.name, s.stars), ('Arun', 1)); // last one who studied
    s.switchChild(meena);
    expect((s.name, s.classLevel, s.stars), ("Meena O'Neil", 6, 3));
    expect(s.savedAnswers.single.question, 'தலைப்பு');
    expect(s.cards, hasLength(3));
    expect(s.dueCards, hasLength(2));
    expect(s.daysLeftText(s.upcomingExams.single), '3 days to go');
    expect(s.gameBest['Speed sums'], 9);
    expect((s.questionsToday, s.streak), (1, 1));
    expect(s.attempts.single.correct, 1);
    expect(s.confusedByTopic, {'Photosynthesis': 1});
    expect((s.checkPin('1234'), s.checkPin('4321')), (true, false));
    expect((await db.loadSettings())['pin'], isNot(contains('1234')));

    s.deleteChild(meena);
    expect(s.name, 'Arun');
    expect(await db.loadChildren(), hasLength(1));
    s.deleteAll();
    expect(await db.loadChildren(), isEmpty);
    expect(await db.loadSettings(), isEmpty);
    expect((s.onboarded, s.saveError), (false, null));
    await db.close();
  });

  final notes = [
    SavedAnswer('What is\nice?', 'Step 1: Water freezes.\n\nAnswer: Ice',
        'Science', DateTime(2026, 3, 1)),
    SavedAnswer(
        'தமிழ் குறிப்பு',
        'தாவரங்கள் சூரிய ஒளியைக் கொண்டு உணவு '
            'தயாரிக்கின்றன.',
        'My note',
        DateTime(2026, 3, 2)),
  ];

  test('markdown and file names', () async {
    final md = utf8
        .decode(await exportNotes(notes, NoteFormat.markdown, childName: 'M'));
    expect(md, startsWith('# Study Buddy notes\n\nName: M\n\n## What is ice?'));
    expect(md, contains('*Science, 01-03-2026*'));
    expect(md, contains('தாவரங்கள்'));
    expect(notesFileName('What is 1/2 + 1/4?', NoteFormat.pdf),
        'study-buddy-what-is-1-2-1-4.pdf');
    expect(notesFileName('தமிழ்', NoteFormat.markdown), 'study-buddy-notes.md');
  });

  testWidgets('pdf is made, with long notes on several pages', (t) async {
    await (FontLoader('BalooThambi2')
          ..addFont(rootBundle.load('assets/fonts/BalooThambi2.ttf')))
        .load();
    final long = SavedAnswer(
        'A long note',
        List.generate(90, (i) => 'Line ${i + 1} of my note.').join('\n'),
        'My note',
        DateTime(2026, 3, 3));
    await t.runAsync(() async {
      final bytes = await exportNotes([...notes, long], NoteFormat.pdf,
          childName: 'Meena');
      expect(latin1.decode(bytes.sublist(0, 5)), '%PDF-');
      final out = Platform.environment['PDF_OUT'];
      if (out != null) File(out).writeAsBytesSync(bytes);
    });
  });
}
