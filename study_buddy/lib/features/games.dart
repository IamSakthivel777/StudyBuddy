import 'dart:async';
import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../config/theme.dart';
import '../core/app_state.dart';
import '../core/game_data.dart';
import '../core/general_knowledge.dart';
import '../core/topics.dart';
import '../shared/owl.dart';
import '../shared/widgets.dart';
import 'extras.dart';
import 'quiz.dart';

class GamesScreen extends ConsumerWidget {
  const GamesScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final best = ref.watch(appProvider).gameBest;
    final text = Theme.of(context).textTheme;
    final games = [
      (
        'Speed sums',
        'How many sums in 60 seconds?',
        Icons.timer_outlined,
        best['Speed sums'],
        () => const SpeedSumsGame()
      ),
      (
        'Memory match',
        'Turn over the cards and find pairs',
        Icons.grid_on_rounded,
        null,
        () => const PickSet('Memory match', memorySets, MemoryGame.new)
      ),
      (
        'Word scramble',
        'Put the letters in order',
        Icons.abc_rounded,
        best['Word scramble'],
        () => const ScrambleGame()
      ),
      (
        'Sort it',
        'Put each word in the right box',
        Icons.move_to_inbox_rounded,
        null,
        () => const PickSet('Sort it', sortSets, SortGame.new)
      ),
      (
        'True or false',
        'Can you spot the wrong facts?',
        Icons.rule_rounded,
        null,
        () => QuizScreen(
            title: 'True or false',
            questions: ([...trueFalse]..shuffle()).take(8).toList())
      ),
      (
        'General knowledge',
        'Ten questions about the world',
        Icons.public_rounded,
        null,
        () => QuizScreen(
            title: 'General knowledge', questions: generalKnowledgeQuiz(10))
      ),
      (
        'Times tables',
        'Ten quick questions',
        Icons.close_rounded,
        null,
        () => const TablesScreen()
      ),
    ];
    return Scaffold(
      appBar: AppBar(title: const Text('Games')),
      body: PageBody(children: [
        const OwlSays('Play and learn! Every game gives you stars.',
            mood: OwlMood.happy),
        for (final (title, about, icon, score, screen) in games)
          Padding(
            padding: const EdgeInsets.only(bottom: 12),
            child: Material(
              color: Palette.card,
              borderRadius: BorderRadius.circular(22),
              child: InkWell(
                borderRadius: BorderRadius.circular(22),
                onTap: () => open(context, screen()),
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Row(children: [
                    Container(
                      width: 56,
                      height: 56,
                      decoration: BoxDecoration(
                          color: Palette.marigold,
                          borderRadius: BorderRadius.circular(16)),
                      child: Icon(icon, size: 34, color: Palette.ink),
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(title, style: text.titleMedium),
                            Text(score == null ? about : 'Your best: $score',
                                style: text.bodyMedium),
                          ]),
                    ),
                  ]),
                ),
              ),
            ),
          ),
      ]),
    );
  }
}

class PickSet<T> extends StatelessWidget {
  const PickSet(this.title, this.sets, this.game, {super.key});
  final String title;
  final Map<String, T> sets;
  final Widget Function(String name, T data) game;

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: Text(title)),
        body: PageBody(children: [
          const OwlSays('Choose one to play.'),
          for (final e in sets.entries)
            Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: OutlinedButton(
                  onPressed: () => open(context, game(e.key, e.value)),
                  child: Text(e.key)),
            ),
        ]),
      );
}

/// End of a game: up to three stars.
class GameOver extends StatelessWidget {
  const GameOver(
      {super.key,
      required this.title,
      required this.result,
      required this.stars,
      required this.onAgain});
  final String title, result;
  final int stars;
  final VoidCallback onAgain;

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: Text(title)),
        body: PageBody(
          bottom: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                FilledButton(
                    onPressed: onAgain, child: const Text('Play again')),
                const SizedBox(height: 10),
                OutlinedButton(
                    onPressed: () =>
                        Navigator.of(context).popUntil((r) => r.isFirst),
                    child: const Text('Back to home')),
              ]),
          children: [
            const SizedBox(height: 24),
            Center(
                child: Owl(
                    size: 170,
                    mood: stars > 1 ? OwlMood.happy : OwlMood.encouraging)),
            const SizedBox(height: 16),
            Text(result,
                textAlign: TextAlign.center,
                style: Theme.of(context).textTheme.headlineMedium),
            const SizedBox(height: 10),
            Semantics(
              label: '$stars stars earned',
              child:
                  Row(mainAxisAlignment: MainAxisAlignment.center, children: [
                for (var i = 0; i < 3; i++)
                  Icon(
                      i < stars
                          ? Icons.star_rounded
                          : Icons.star_outline_rounded,
                      size: 56,
                      color: i < stars ? Palette.marigold : Palette.inkSoft),
              ]),
            ),
          ],
        ),
      );
}

class SpeedSumsGame extends ConsumerStatefulWidget {
  const SpeedSumsGame({super.key});
  @override
  ConsumerState<SpeedSumsGame> createState() => _SpeedSumsState();
}

class _SpeedSumsState extends ConsumerState<SpeedSumsGame> {
  static const _seconds = 60;
  final _random = Random();
  late var _sum = _new();
  Timer? _timer;
  int _left = _seconds, _score = 0;
  String? _missed;

  QuizQuestion _new() => speedSum(ref.read(appProvider).classLevel, _random);

  void _start() {
    setState(() {
      _left = _seconds;
      _score = 0;
      _missed = null;
      _sum = _new();
    });
    _timer = Timer.periodic(const Duration(seconds: 1), (t) {
      setState(() => _left--);
      if (_left == 0) {
        t.cancel();
        ref.read(appProvider).logGame('Speed sums', _stars, score: _score);
      }
    });
  }

  int get _stars => _score >= 15 ? 3 : (_score >= 8 ? 2 : (_score > 0 ? 1 : 0));

  void _answer(int i) => setState(() {
        final right = i == _sum.answer;
        if (right) _score++;
        _missed = right ? null : _sum.why;
        _sum = _new();
      });

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    if (_timer == null) {
      return Scaffold(
        appBar: AppBar(title: const Text('Speed sums')),
        body: PageBody(
          bottom: FilledButton(onPressed: _start, child: const Text('Start')),
          children: const [
            SizedBox(height: 8),
            OwlSays('Do as many sums as you can in 60 seconds. Ready?',
                big: true),
          ],
        ),
      );
    }
    if (_left == 0) {
      return GameOver(
          title: 'Speed sums',
          result: '$_score sums right!',
          stars: _stars,
          onAgain: _start);
    }
    return Scaffold(
      appBar: AppBar(title: Text('$_left seconds left')),
      body: PageBody(children: [
        ClipRRect(
          borderRadius: BorderRadius.circular(8),
          child: LinearProgressIndicator(
              value: _left / _seconds,
              minHeight: 16,
              color: Palette.leaf,
              backgroundColor: Palette.card),
        ),
        const SizedBox(height: 16),
        Text('Score: $_score', style: text.titleLarge),
        const SizedBox(height: 28),
        Text('${_sum.text} = ?',
            textAlign: TextAlign.center,
            style: text.headlineMedium!.copyWith(fontSize: 46)),
        const SizedBox(height: 28),
        GridView.count(
          crossAxisCount: 2,
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          mainAxisSpacing: 12,
          crossAxisSpacing: 12,
          childAspectRatio: 1.9,
          children: [
            for (var i = 0; i < 4; i++)
              OutlinedButton(
                  onPressed: () => _answer(i),
                  child: Text(_sum.options[i], style: text.headlineMedium)),
          ],
        ),
        const SizedBox(height: 20),
        Text(_missed == null ? '' : 'Not quite: $_missed',
            textAlign: TextAlign.center, style: text.titleMedium),
      ]),
    );
  }
}

class MemoryGame extends ConsumerStatefulWidget {
  const MemoryGame(this.name, this.pairs, {super.key});
  final String name;
  final List<(String, String)> pairs;
  @override
  ConsumerState<MemoryGame> createState() => _MemoryState();
}

class _MemoryState extends ConsumerState<MemoryGame> {
  static const _pairs = 6;
  late List<(int, String)> _cards;
  final Set<int> _found = {};
  List<int> _up = [];
  int _moves = 0;
  Timer? _hide;

  @override
  void initState() {
    super.initState();
    _deal();
  }

  void _deal() {
    final set = ([...widget.pairs]..shuffle()).take(_pairs).toList();
    _cards = [
      for (final (i, p) in set.indexed) ...[(i, p.$1), (i, p.$2)]
    ]..shuffle();
    _found.clear();
    _up = [];
    _moves = 0;
  }

  int get _stars => _moves <= 10 ? 3 : (_moves <= 16 ? 2 : 1);

  void _tap(int i) {
    if (_up.contains(i) || _found.contains(_cards[i].$1)) return;
    if (_up.length == 2) {
      _hide?.cancel();
      _up = [];
    }
    setState(() => _up = [..._up, i]);
    if (_up.length < 2) return;
    _moves++;
    if (_cards[_up[0]].$1 == _cards[_up[1]].$1) {
      setState(() {
        _found.add(_cards[i].$1);
        _up = [];
      });
      if (_found.length == _pairs) {
        ref.read(appProvider).logGame('Memory match', _stars);
      }
    } else {
      _hide = Timer(
          const Duration(milliseconds: 1600), () => setState(() => _up = []));
    }
  }

  @override
  void dispose() {
    _hide?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (_found.length == _pairs) {
      return GameOver(
          title: 'Memory match',
          result: 'All pairs found in $_moves turns!',
          stars: _stars,
          onAgain: () => setState(_deal));
    }
    return Scaffold(
      appBar: AppBar(title: Text(widget.name)),
      body: PageBody(children: [
        Text('Turns: $_moves   Pairs: ${_found.length} of $_pairs',
            style: Theme.of(context).textTheme.titleMedium),
        const SizedBox(height: 14),
        GridView.count(
          crossAxisCount: 3,
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          mainAxisSpacing: 10,
          crossAxisSpacing: 10,
          childAspectRatio: 0.92,
          children: [
            for (final (i, c) in _cards.indexed) _card(context, i, c),
          ],
        ),
      ]),
    );
  }

  Widget _card(BuildContext context, int i, (int, String) c) {
    final found = _found.contains(c.$1), up = found || _up.contains(i);
    return Semantics(
      button: !up,
      label: up ? c.$2 : 'Card ${i + 1}, face down',
      excludeSemantics: true,
      onTap: () => _tap(i),
      child: Material(
        key: Key('memory-$i'),
        color: found
            ? Palette.leafTint
            : (up ? Palette.marigoldTint : Palette.sky),
        borderRadius: BorderRadius.circular(16),
        child: InkWell(
          borderRadius: BorderRadius.circular(16),
          onTap: () => _tap(i),
          child: Padding(
            padding: const EdgeInsets.all(6),
            child: Center(
              child: up
                  ? _Fit(c.$2)
                  : const Icon(Icons.question_mark_rounded,
                      size: 38, color: Colors.white),
            ),
          ),
        ),
      ),
    );
  }
}

/// Wraps between words, and shrinks so that long words never break.
class _Fit extends StatelessWidget {
  const _Fit(this.text);
  final String text;

  @override
  Widget build(BuildContext context) => FittedBox(
        fit: BoxFit.scaleDown,
        child: Text(text.replaceAll(' ', '\n'),
            textAlign: TextAlign.center,
            style:
                Theme.of(context).textTheme.titleMedium!.copyWith(height: 1.1)),
      );
}

class ScrambleGame extends ConsumerStatefulWidget {
  const ScrambleGame({super.key});
  @override
  ConsumerState<ScrambleGame> createState() => _ScrambleState();
}

class _ScrambleState extends ConsumerState<ScrambleGame> {
  static const _rounds = 5;
  late List<(String, String)> _words;
  late List<String> _letters;
  List<int> _used = [];
  int _round = 0, _score = 0;
  bool _shown = false;

  @override
  void initState() {
    super.initState();
    _begin();
  }

  void _begin() {
    _words = ([...scrambleWords]..shuffle()).take(_rounds).toList();
    _round = 0;
    _score = 0;
    _mix();
  }

  void _mix() {
    final word = _words[_round].$1;
    do {
      _letters = word.split('')..shuffle();
    } while (_letters.join() == word);
    _used = [];
    _shown = false;
  }

  String get _word => _words[_round].$1;
  String get _typed => [for (final i in _used) _letters[i]].join();
  bool get _right => _typed == _word;
  int get _stars => _score == 5 ? 3 : (_score >= 3 ? 2 : (_score > 0 ? 1 : 0));

  void _next() {
    if (_right && !_shown) _score++;
    _round++;
    if (_round < _rounds) {
      _mix();
    } else {
      ref.read(appProvider).logGame('Word scramble', _stars, score: _score);
    }
    setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    if (_round == _rounds) {
      return GameOver(
          title: 'Word scramble',
          result: '$_score of $_rounds words!',
          stars: _stars,
          onAgain: () => setState(_begin));
    }
    final done = _right || _shown;
    final full = _used.length == _letters.length;
    final slots = _shown ? _word : _typed;
    return Scaffold(
      appBar: AppBar(title: Text('Word ${_round + 1} of $_rounds')),
      body: PageBody(
        bottom: done
            ? FilledButton(onPressed: _next, child: const Text('Next'))
            : OutlinedButton(
                onPressed: () => setState(() => _shown = true),
                child: const Text('Show me the word')),
        children: [
          OwlSays(
              _shown
                  ? 'The word is $_word. You will get the next one!'
                  : _right
                      ? 'Yes! $_word is right.'
                      : full
                          ? 'Not yet. Take some letters back and try again.'
                          : 'Clue: ${_words[_round].$2}',
              mood: _right && !_shown ? OwlMood.happy : OwlMood.idle),
          Semantics(
            label: 'Your word: ${slots.split('').join(' ')}',
            excludeSemantics: true,
            child: Wrap(
                alignment: WrapAlignment.center,
                spacing: 6,
                runSpacing: 6,
                children: [
                  for (var i = 0; i < _word.length; i++)
                    Container(
                      width: 34,
                      height: 48,
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                          color: done ? Palette.leafTint : Palette.card,
                          borderRadius: BorderRadius.circular(10)),
                      child: FittedBox(
                          child: Text(i < slots.length ? slots[i] : ' ',
                              style: text.titleLarge)),
                    ),
                ]),
          ),
          const SizedBox(height: 28),
          if (!done) ...[
            Wrap(
                alignment: WrapAlignment.center,
                spacing: 10,
                runSpacing: 10,
                children: [
                  for (final (i, l) in _letters.indexed)
                    SizedBox(
                      width: 64,
                      height: 64,
                      child: FilledButton(
                          key: Key('letter-$i'),
                          style:
                              FilledButton.styleFrom(padding: EdgeInsets.zero),
                          onPressed: _used.contains(i)
                              ? null
                              : () => setState(() => _used = [..._used, i]),
                          child: Text(l)),
                    ),
                ]),
            const SizedBox(height: 14),
            Center(
              child: TextButton.icon(
                  onPressed: _used.isEmpty
                      ? null
                      : () => setState(
                          () => _used = _used.sublist(0, _used.length - 1)),
                  icon: const Icon(Icons.undo_rounded),
                  label: const Text('Take back a letter')),
            ),
          ],
        ],
      ),
    );
  }
}

class SortGame extends ConsumerStatefulWidget {
  const SortGame(this.name, this.boxes, {super.key});
  final String name;
  final Map<String, List<String>> boxes;
  @override
  ConsumerState<SortGame> createState() => _SortState();
}

class _SortState extends ConsumerState<SortGame> {
  late List<(String, String)> _items;
  int _at = 0, _score = 0;
  String? _message;
  bool _good = true;

  @override
  void initState() {
    super.initState();
    _begin();
  }

  void _begin() {
    _items = [
      for (final e in widget.boxes.entries)
        for (final w in e.value) (w, e.key)
    ]..shuffle();
    _at = _score = 0;
    _message = null;
  }

  int get _stars => _score == _items.length
      ? 3
      : (_score * 3 >= _items.length * 2 ? 2 : (_score > 0 ? 1 : 0));

  void _put(String box) {
    final (word, right) = _items[_at];
    setState(() {
      _good = box == right;
      if (_good) _score++;
      _message = _good ? 'Yes! $word: $right.' : 'Oh! $word: $right.';
      _at++;
    });
    if (_at == _items.length) ref.read(appProvider).logGame('Sort it', _stars);
  }

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    if (_at == _items.length) {
      return GameOver(
          title: 'Sort it',
          result: '$_score of ${_items.length} right!',
          stars: _stars,
          onAgain: () => setState(_begin));
    }
    final word = _items[_at].$1;
    Widget tile(double lift) => Material(
          color: Palette.marigold,
          elevation: lift,
          borderRadius: BorderRadius.circular(22),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 34, vertical: 24),
            child: Text(word, style: text.headlineMedium),
          ),
        );
    return Scaffold(
      appBar: AppBar(title: Text(widget.name)),
      body: PageBody(children: [
        OwlSays(_message ?? 'Drag the word to its box, or tap the box.',
            mood: _message == null
                ? OwlMood.idle
                : _good
                    ? OwlMood.happy
                    : OwlMood.encouraging),
        Center(
          child: Draggable<String>(
              data: word,
              feedback: tile(8),
              childWhenDragging: Opacity(opacity: 0.3, child: tile(0)),
              child: tile(0)),
        ),
        const SizedBox(height: 10),
        Text('${_at + 1} of ${_items.length}',
            textAlign: TextAlign.center, style: text.bodyMedium),
        const SizedBox(height: 18),
        for (final box in widget.boxes.keys)
          Padding(
            padding: const EdgeInsets.only(bottom: 12),
            child: DragTarget<String>(
              onAcceptWithDetails: (_) => _put(box),
              builder: (_, over, __) => OutlinedButton(
                  style: OutlinedButton.styleFrom(
                      minimumSize: const Size(64, 84),
                      backgroundColor:
                          over.isEmpty ? Palette.card : Palette.marigoldTint),
                  onPressed: () => _put(box),
                  child: Text(box, style: text.titleLarge)),
            ),
          ),
      ]),
    );
  }
}
