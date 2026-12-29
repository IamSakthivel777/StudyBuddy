import 'dart:async';

import 'maths.dart';
import 'topics.dart';

enum ExplainMode { answer, hint, steps, simpler, example }

/// Sums start with a hint, so that the child can try first. Corrections need
/// their reason. Everything else is answered straight away.
ExplainMode firstMode(String question) => looksLikeSum(question)
    ? ExplainMode.hint
    : RegExp(r'^\s*correct (this|the)\b', caseSensitive: false)
            .hasMatch(question)
        ? ExplainMode.steps
        : ExplainMode.answer;

/// [ok] is false for messages that are not an answer, such as "ask at home".
class Reply {
  const Reply(this.text, {this.ok = true});
  final String text;
  final bool ok;
}

/// Why there can be no answer now, in words for the child.
class BrainUnavailable implements Exception {
  const BrainUnavailable(this.message);
  final String message;
}

/// Everything the screens need from the AI. The on-device model will implement
/// this too, so the screens do not have to change.
abstract interface class StudyEngine {
  /// Whether answers are written by a real model.
  bool get isAi;

  Topic? topicFor(String question);

  /// Gets ready while the child is still asking, so the answer comes sooner.
  Future<void> warmUp(int classLevel);

  /// Emits the answer so far, growing until it is complete.
  /// [previous] is the answer the child did not understand.
  Stream<Reply> explain(String question, ExplainMode mode,
      {int classLevel, String? previous});
}

/// Plays back the sample lessons. This is not AI.
class DemoEngine implements StudyEngine {
  const DemoEngine();

  static const notConnected =
      'I can only answer sample questions for now, because my AI brain is not '
      'connected yet. Go back and try "What is photosynthesis?"';

  @override
  bool get isAi => false;

  @override
  Future<void> warmUp(int classLevel) async {}

  @override
  Topic? topicFor(String question) {
    final words =
        ' ${question.toLowerCase().replaceAll(RegExp(r'[^a-z0-9/]+'), ' ')} ';
    for (final t in topics) {
      if (t.keywords
          .any((k) => words.contains(' $k ') || words.contains(' ${k}s '))) {
        return t;
      }
    }
    return null;
  }

  @override
  Stream<Reply> explain(String question, ExplainMode mode,
      {int classLevel = 6, String? previous}) {
    final t = topicFor(question);
    final text = t == null
        ? notConnected
        : switch (mode) {
            ExplainMode.answer => t.simpler,
            ExplainMode.hint => t.hint,
            ExplainMode.steps => t.steps,
            ExplainMode.simpler => t.simpler,
            ExplainMode.example => t.example,
          };
    final words = text.split(' ');
    Timer? timer;
    late final StreamController<Reply> out;
    out = StreamController<Reply>(
      onListen: () {
        var shown = 0;
        timer = Timer.periodic(const Duration(milliseconds: 45), (timer) {
          out.add(Reply(words.take(++shown).join(' '), ok: t != null));
          if (shown == words.length) {
            timer.cancel();
            out.close();
          }
        });
      },
      onCancel: () => timer?.cancel(),
    );
    return out.stream;
  }
}
