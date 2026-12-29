import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../config/theme.dart';
import '../core/app_state.dart';
import '../core/topics.dart';
import '../shared/owl.dart';
import '../shared/widgets.dart';

class QuizPicker extends StatelessWidget {
  const QuizPicker({super.key});

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: const Text('Quiz')),
        body: PageBody(children: [
          const OwlSays('Pick a topic. Five questions, one star for each '
              'right answer!'),
          FilledButton.icon(
              onPressed: () {
                final all = [for (final t in topics) ...t.quiz]..shuffle();
                open(
                    context,
                    QuizScreen(
                        title: 'Surprise quiz',
                        questions: all.take(5).toList()));
              },
              icon: const Icon(Icons.shuffle_rounded),
              label: const Text('Surprise quiz')),
          const SizedBox(height: 16),
          for (final t in topics)
            Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: OutlinedButton(
                onPressed: () => open(
                    context, QuizScreen(title: t.title, questions: t.quiz)),
                style: OutlinedButton.styleFrom(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 20, vertical: 14)),
                child: Row(children: [
                  Expanded(child: Text(t.title)),
                  Text(t.subject,
                      style: Theme.of(context)
                          .textTheme
                          .bodyMedium!
                          .copyWith(color: Palette.inkSoft)),
                ]),
              ),
            ),
        ]),
      );
}

class QuizScreen extends ConsumerStatefulWidget {
  const QuizScreen({super.key, required this.title, required this.questions});
  final String title;
  final List<QuizQuestion> questions;
  @override
  ConsumerState<QuizScreen> createState() => _QuizScreenState();
}

class _QuizScreenState extends ConsumerState<QuizScreen> {
  final List<(QuizQuestion, bool)> _results = [];
  int _index = 0;
  int? _picked;
  bool _done = false;

  void _pick(int i) {
    final q = widget.questions[_index];
    setState(() {
      _picked = i;
      _results.add((q, i == q.answer));
    });
  }

  void _next() {
    if (_index + 1 < widget.questions.length) {
      setState(() {
        _index++;
        _picked = null;
      });
    } else {
      ref.read(appProvider).logQuiz(widget.title, _results);
      setState(() => _done = true);
    }
  }

  void _restart() => setState(() {
        _results.clear();
        _index = 0;
        _picked = null;
        _done = false;
      });

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final total = widget.questions.length;
    if (_done) {
      final correct = _results.where((r) => r.$2).length;
      return Scaffold(
        appBar: AppBar(title: Text(widget.title)),
        body: PageBody(
          bottom: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                FilledButton(
                    onPressed: () =>
                        Navigator.of(context).popUntil((r) => r.isFirst),
                    child: const Text('Back to home')),
                const SizedBox(height: 10),
                OutlinedButton(
                    onPressed: _restart, child: const Text('Play again')),
              ]),
          children: [
            const SizedBox(height: 24),
            Center(
                child: Owl(
                    size: 180,
                    mood: correct * 2 > total
                        ? OwlMood.happy
                        : OwlMood.encouraging)),
            const SizedBox(height: 20),
            Text('$correct out of $total',
                textAlign: TextAlign.center, style: text.headlineMedium),
            const SizedBox(height: 10),
            Semantics(
              label: '$correct stars earned',
              child: Wrap(alignment: WrapAlignment.center, children: [
                for (var i = 0; i < total; i++)
                  Icon(
                      i < correct
                          ? Icons.star_rounded
                          : Icons.star_outline_rounded,
                      size: 48,
                      color: i < correct ? Palette.marigold : Palette.inkSoft),
              ]),
            ),
            const SizedBox(height: 14),
            Text(
                correct == total
                    ? 'Every single one! Brilliant.'
                    : correct * 2 > total
                        ? 'Great work! You know a lot about this.'
                        : 'Good try! Read it once more and play again.',
                textAlign: TextAlign.center,
                style: text.bodyLarge),
          ],
        ),
      );
    }

    final q = widget.questions[_index];
    final picked = _picked;
    return Scaffold(
      appBar: AppBar(title: Text(widget.title)),
      body: PageBody(
        bottom: picked == null
            ? null
            : FilledButton(
                onPressed: _next,
                child: Text(
                    _index + 1 < total ? 'Next question' : 'See my stars')),
        children: [
          Text('Question ${_index + 1} of $total',
              style: text.bodyMedium!.copyWith(color: Palette.inkSoft)),
          const SizedBox(height: 6),
          Text(q.text, style: text.headlineMedium),
          const SizedBox(height: 20),
          AnswerOptions(question: q, picked: picked, onPick: _pick),
          if (picked != null) ...[
            const SizedBox(height: 8),
            OwlSays('${picked == q.answer ? 'Yes!' : 'Not quite.'} ${q.why}',
                mood: picked == q.answer ? OwlMood.happy : OwlMood.encouraging),
          ],
        ],
      ),
    );
  }
}

class AnswerOptions extends StatelessWidget {
  const AnswerOptions(
      {super.key,
      required this.question,
      required this.picked,
      required this.onPick});
  final QuizQuestion question;
  final int? picked;
  final ValueChanged<int> onPick;

  @override
  Widget build(BuildContext context) => Column(children: [
        for (var i = 0; i < question.options.length; i++)
          _Option(
              text: question.options[i],
              state: picked == null
                  ? _Mark.open
                  : i == question.answer
                      ? _Mark.right
                      : i == picked
                          ? _Mark.wrong
                          : _Mark.dim,
              onTap: picked == null ? () => onPick(i) : null),
      ]);
}

enum _Mark { open, right, wrong, dim }

class _Option extends StatelessWidget {
  const _Option({required this.text, required this.state, this.onTap});
  final String text;
  final _Mark state;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final (fill, edge, icon) = switch (state) {
      _Mark.right => (
          Palette.leafTint,
          Palette.leaf,
          Icons.check_circle_rounded
        ),
      _Mark.wrong => (Palette.coralTint, Palette.coral, Icons.cancel_rounded),
      _ => (Palette.card, Palette.line, null),
    };
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Semantics(
        button: true,
        value: switch (state) {
          _Mark.right => 'Correct answer',
          _Mark.wrong => 'Your answer, not correct',
          _ => null,
        },
        child: Material(
          color: fill,
          shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(18),
              side: BorderSide(color: edge, width: 2.5)),
          child: InkWell(
            borderRadius: BorderRadius.circular(18),
            onTap: onTap,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 18),
              child: Row(children: [
                Expanded(
                    child: Text(text,
                        style: Theme.of(context).textTheme.titleMedium)),
                if (icon != null) Icon(icon, color: edge, size: 30),
              ]),
            ),
          ),
        ),
      ),
    );
  }
}
