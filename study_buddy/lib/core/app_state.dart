import 'dart:convert';
import 'dart:math';

import 'package:crypto/crypto.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/legacy.dart';

import 'database.dart';
import 'general_knowledge.dart';
import 'kural.dart';
import 'study_engine.dart';
import 'topics.dart';

class Flashcard {
  Flashcard(this.front, this.back, this.topic, this.due);
  final String front, back, topic;
  DateTime due;
  int intervalDays = 0;
}

class QuizAttempt {
  const QuizAttempt(this.topic, this.correct, this.total);
  final String topic;
  final int correct, total;
}

class SavedAnswer {
  const SavedAnswer(this.question, this.text, this.subject, this.date);
  final String question, text, subject;
  final DateTime date;
}

class Exam {
  const Exam(this.subject, this.date);
  final String subject;
  final DateTime date;
}

class AppBadge {
  const AppBadge(this.title, this.how, this.won);
  final String title, how;
  final bool won;
}

/// The data of the child who is studying now. Every change is written to the
/// database on this device.
class AppState extends ChangeNotifier {
  AppState(
      {this.engine = const DemoEngine(), this.db, DateTime Function()? clock})
      : now = clock ?? DateTime.now;

  final StudyEngine engine;
  final DateTime Function() now;

  /// Null in tests, or if the device refuses to open a database.
  final AppDatabase? db;
  String? saveError;

  final Map<String, ChildRow> _children = {};
  String? _childId;
  String? _pinHash;

  List<ChildRow> get children => _children.values.toList();
  String? get childId => _childId;
  bool get onboarded => _childId != null;
  String name = '';
  int classLevel = 6;
  int stars = 0;
  final Map<String, int> questionsBySubject = {};
  final Map<String, int> confusedByTopic = {};
  final List<QuizAttempt> attempts = [];
  final List<Flashcard> cards = [];
  final List<SavedAnswer> savedAnswers = [];
  final List<Exam> _exams = [];
  final Map<String, int> gameBest = {};
  final Set<DateTime> _activeDays = {};
  final Map<DateTime, int> _questionsByDay = {};
  int _bestStreak = 0;
  bool _perfectQuiz = false, _perfectTable = false;

  static const dailyGoal = 5;

  DateTime? _dailyDay;
  String _dailyAnswer = '';

  int get questionsToday => _questionsByDay[_Days.day(now())] ?? 0;

  /// Counts calendar days, so every child sees the same ones on the same day.
  int get _dayNumber {
    final t = now();
    return DateTime.utc(t.year, t.month, t.day)
        .difference(DateTime.utc(2026))
        .inDays;
  }

  Kural get dailyKural => kurals[_dayNumber % kurals.length];

  QuizQuestion get dailyQuestion =>
      generalKnowledge(_dayNumber * 23, Random(_dayNumber));

  /// The option chosen today, or null.
  int? get dailyPick {
    if (_dailyDay != _Days.day(now())) return null;
    final i = dailyQuestion.options.indexOf(_dailyAnswer);
    return i < 0 ? null : i;
  }

  void answerDaily(int option) {
    if (dailyPick != null) return;
    final q = dailyQuestion;
    _dailyDay = _Days.day(now());
    _dailyAnswer = q.options[option];
    if (option == q.answer) stars++;
    _active();
    notifyListeners();
  }

  bool isSaved(String question, String text) =>
      savedAnswers.any((a) => a.question == question && a.text == text);

  void saveAnswer(String question, String text, String subject) {
    if (isSaved(question, text)) return;
    savedAnswers.add(SavedAnswer(question, text, subject, now()));
    notifyListeners();
  }

  void removeAnswer(SavedAnswer a) {
    savedAnswers.remove(a);
    notifyListeners();
  }

  int daysLeft(Exam e) {
    final t = now();
    return DateTime.utc(e.date.year, e.date.month, e.date.day)
        .difference(DateTime.utc(t.year, t.month, t.day))
        .inDays;
  }

  String daysLeftText(Exam e) => switch (daysLeft(e)) {
        0 => 'Today. All the best!',
        1 => 'Tomorrow',
        final d => '$d days to go',
      };

  /// Soonest first; exams that are over drop off.
  List<Exam> get upcomingExams => _exams.where((e) => daysLeft(e) >= 0).toList()
    ..sort((a, b) => a.date.compareTo(b.date));

  void addExam(String subject, DateTime date) {
    _exams.add(Exam(subject, date));
    notifyListeners();
  }

  void removeExam(Exam e) {
    _exams.remove(e);
    notifyListeners();
  }

  List<AppBadge> get badges => [
        AppBadge(
            'First question', 'Ask your first question', questionsAsked > 0),
        AppBadge('Goal getter', 'Ask $dailyGoal questions in one day',
            _questionsByDay.values.any((n) => n >= dailyGoal)),
        AppBadge('Quiz star', 'Get every answer right in a quiz', _perfectQuiz),
        AppBadge(
            'Table champion', 'Get a whole times table right', _perfectTable),
        AppBadge('Card collector', 'Save 9 cards', cards.length >= 9),
        AppBadge('Seven in a row', 'Study 7 days in a row', _bestStreak >= 7),
      ];

  /// Reads all children, and opens the one who studied last.
  Future<void> load() async {
    final db = this.db;
    if (db == null) return;
    for (final c in await db.loadChildren()) {
      _children[c.id] = c;
    }
    final settings = await db.loadSettings();
    _pinHash = settings['pin'];
    onlineVoice = settings['online_voice'] == 'yes';
    final last = _children[settings['last_child']] ?? children.firstOrNull;
    if (last != null) _open(last);
    super.notifyListeners();
  }

  void finishOnboarding(String childName, int level) =>
      addChild(childName, level);

  void addChild(String childName, int level) {
    final id = '${DateTime.now().microsecondsSinceEpoch}-${_children.length}';
    _open((id: id, name: childName.trim(), classLevel: level, data: const {}));
    _remember();
    notifyListeners();
  }

  void switchChild(String id) {
    final next = _children[id];
    if (next == null || id == _childId) return;
    _open(next);
    _remember();
    notifyListeners();
  }

  void _remember() => _write((db) => db.saveSetting('last_child', _childId!));

  @override
  void notifyListeners() {
    final id = _childId;
    if (id != null) {
      final row = (id: id, name: name, classLevel: classLevel, data: _toJson());
      _children[id] = row;
      _write((db) => db.saveChild(row));
    }
    super.notifyListeners();
  }

  Future<void> _write(Future<void> Function(AppDatabase) action) async {
    final db = this.db;
    if (db == null) return;
    try {
      await action(db);
    } catch (e) {
      saveError = '$e';
      super.notifyListeners();
    }
  }

  void rename(String childName, int level) {
    name = childName.trim();
    classLevel = level;
    notifyListeners();
  }

  void setClass(int level) => rename(name, level);

  /// A parent's choice: speech may be sent to the phone's online service.
  bool onlineVoice = false;

  void setOnlineVoice(bool on) {
    onlineVoice = on;
    _write((db) => db.saveSetting('online_voice', on ? 'yes' : 'no'));
    super.notifyListeners();
  }

  bool get hasPin => _pinHash != null;

  static String _hash(String salt, String pin) =>
      '$salt:${sha256.convert(utf8.encode('$salt:$pin'))}';

  void setPin(String value) {
    final r = Random.secure();
    final salt = [for (var i = 0; i < 16; i++) r.nextInt(256)];
    _pinHash = _hash(base64Url.encode(salt), value);
    _write((db) => db.saveSetting('pin', _pinHash!));
    super.notifyListeners();
  }

  bool checkPin(String value) =>
      _pinHash != null && _hash(_pinHash!.split(':').first, value) == _pinHash;

  void logGame(String game, int earned, {int? score}) {
    stars += earned;
    if (score != null && score > (gameBest[game] ?? -1)) gameBest[game] = score;
    _active();
    notifyListeners();
  }

  int get questionsAsked =>
      questionsBySubject.values.fold(0, (sum, n) => sum + n);

  int get streak {
    var day = _Days.day(now());
    if (!_activeDays.contains(day)) day = _Days.previous(day);
    var n = 0;
    while (_activeDays.contains(day)) {
      n++;
      day = _Days.previous(day);
    }
    return n;
  }

  void _active() {
    _activeDays.add(_Days.day(now()));
    if (streak > _bestStreak) _bestStreak = streak;
  }

  void logQuestion(Topic? topic) {
    final subject = topic?.subject ?? 'Other';
    _questionsByDay.update(_Days.day(now()), (n) => n + 1, ifAbsent: () => 1);
    questionsBySubject.update(subject, (n) => n + 1, ifAbsent: () => 1);
    _active();
    notifyListeners();
  }

  void logConfused(Topic topic) {
    confusedByTopic.update(topic.title, (n) => n + 1, ifAbsent: () => 1);
    notifyListeners();
  }

  void logUnderstood() {
    stars++;
    notifyListeners();
  }

  void logQuiz(String title, List<(QuizQuestion, bool)> results) {
    final correct = results.where((r) => r.$2).length;
    // A mixed quiz counts towards each topic it covered.
    for (final t in topics) {
      final mine = results.where((r) => t.quiz.contains(r.$1));
      if (mine.isNotEmpty) {
        attempts.add(
            QuizAttempt(t.title, mine.where((r) => r.$2).length, mine.length));
      }
    }
    stars += correct;
    if (correct == results.length) {
      title.startsWith('Table of') ? _perfectTable = true : _perfectQuiz = true;
    }
    _active();
    notifyListeners();
  }

  double? get quizAccuracy => _accuracy(attempts);

  double? _accuracy(Iterable<QuizAttempt> list) {
    final total = list.fold(0, (s, a) => s + a.total);
    return total == 0 ? null : list.fold(0, (s, a) => s + a.correct) / total;
  }

  /// Spec rule: quiz accuracy under 60%, or "I don't get it" twice.
  List<String> get weakTopics => [
        for (final t in topics)
          if ((_accuracy(attempts.where((a) => a.topic == t.title)) ?? 1) <
                  0.6 ||
              (confusedByTopic[t.title] ?? 0) >= 2)
            t.title
      ];

  bool hasCards(Topic topic) => cards.any((c) => c.topic == topic.title);

  void saveCards(Topic topic) {
    if (hasCards(topic)) return;
    cards.addAll(
        topic.cards.map((c) => Flashcard(c.$1, c.$2, topic.title, now())));
    notifyListeners();
  }

  List<Flashcard> get dueCards =>
      cards.where((c) => !c.due.isAfter(now())).toList();

  void reviewCard(Flashcard card, {required bool known}) {
    card.intervalDays = !known
        ? 0
        : switch (card.intervalDays) {
            0 => 1,
            1 => 3,
            final d => (d * 2.5).round(),
          };
    card.due = now().add(Duration(days: card.intervalDays));
    _active();
    notifyListeners();
  }

  void _clear() {
    name = '';
    classLevel = 6;
    stars = 0;
    questionsBySubject.clear();
    confusedByTopic.clear();
    attempts.clear();
    cards.clear();
    savedAnswers.clear();
    gameBest.clear();
    _exams.clear();
    _activeDays.clear();
    _questionsByDay.clear();
    _dailyDay = null;
    _dailyAnswer = '';
    _bestStreak = 0;
    _perfectQuiz = _perfectTable = false;
  }

  /// Removes one child, and opens another if there is one.
  void deleteChild(String id) {
    _children.remove(id);
    _write((db) => db.deleteChild(id));
    if (id == _childId) {
      final next = children.firstOrNull;
      if (next == null) {
        _childId = null;
        _clear();
      } else {
        _open(next);
        _remember();
      }
    }
    notifyListeners();
  }

  void deleteAll() {
    _children.clear();
    _childId = null;
    _pinHash = null;
    onlineVoice = false;
    _clear();
    _write((db) => db.deleteEverything());
    notifyListeners();
  }

  Map<String, dynamic> _toJson() => {
        'stars': stars,
        'questionsBySubject': {...questionsBySubject},
        'confusedByTopic': {...confusedByTopic},
        'attempts': [
          for (final a in attempts) [a.topic, a.correct, a.total]
        ],
        'cards': [
          for (final c in cards)
            {
              'front': c.front,
              'back': c.back,
              'topic': c.topic,
              'due': c.due.toIso8601String(),
              'interval': c.intervalDays,
            }
        ],
        'notes': [
          for (final n in savedAnswers)
            {
              'title': n.question,
              'text': n.text,
              'subject': n.subject,
              'date': n.date.toIso8601String(),
            }
        ],
        'exams': [
          for (final e in _exams) [e.subject, e.date.toIso8601String()]
        ],
        'gameBest': {...gameBest},
        'daily': [_dailyDay?.toIso8601String(), _dailyAnswer],
        'activeDays': [for (final d in _activeDays) d.toIso8601String()],
        'questionsByDay': {
          for (final e in _questionsByDay.entries)
            e.key.toIso8601String(): e.value
        },
        'bestStreak': _bestStreak,
        'perfectQuiz': _perfectQuiz,
        'perfectTable': _perfectTable,
      };

  void _open(ChildRow c) {
    _clear();
    _childId = c.id;
    name = c.name;
    classLevel = c.classLevel;
    final d = c.data;
    List<dynamic> list(String k) => d[k] as List<dynamic>? ?? const [];
    Map<String, int> counts(String k) =>
        (d[k] as Map<String, dynamic>? ?? const {}).cast<String, int>();
    stars = d['stars'] as int? ?? 0;
    questionsBySubject.addAll(counts('questionsBySubject'));
    confusedByTopic.addAll(counts('confusedByTopic'));
    gameBest.addAll(counts('gameBest'));
    for (final a in list('attempts')) {
      attempts.add(QuizAttempt(a[0] as String, a[1] as int, a[2] as int));
    }
    for (final c in list('cards')) {
      cards.add(Flashcard(c['front'] as String, c['back'] as String,
          c['topic'] as String, DateTime.parse(c['due'] as String))
        ..intervalDays = c['interval'] as int);
    }
    for (final n in list('notes')) {
      savedAnswers.add(SavedAnswer(n['title'] as String, n['text'] as String,
          n['subject'] as String, DateTime.parse(n['date'] as String)));
    }
    for (final e in list('exams')) {
      _exams.add(Exam(e[0] as String, DateTime.parse(e[1] as String)));
    }
    _activeDays
        .addAll(list('activeDays').map((day) => DateTime.parse(day as String)));
    _questionsByDay.addAll(counts('questionsByDay')
        .map((day, n) => MapEntry(DateTime.parse(day), n)));
    if (list('daily') case [final String day, final String answer]) {
      _dailyDay = DateTime.parse(day);
      _dailyAnswer = answer;
    }
    _bestStreak = d['bestStreak'] as int? ?? 0;
    _perfectQuiz = d['perfectQuiz'] as bool? ?? false;
    _perfectTable = d['perfectTable'] as bool? ?? false;
  }
}

abstract final class _Days {
  static DateTime day(DateTime t) => DateTime(t.year, t.month, t.day);
  static DateTime previous(DateTime t) => DateTime(t.year, t.month, t.day - 1);
}

final appProvider = ChangeNotifierProvider<AppState>((ref) => AppState());
