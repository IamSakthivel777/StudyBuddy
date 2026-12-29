import 'dart:math';

import 'topics.dart';

/// Ten shuffled questions on one times table.
List<QuizQuestion> tableQuiz(int n, [Random? random]) {
  final r = random ?? Random();
  final by = [for (var i = 1; i <= 10; i++) i]..shuffle(r);
  return [
    for (final k in by)
      () {
        final right = n * k;
        final wrong = <int>{
          n * (k + 1),
          if (k > 1) n * (k - 1),
          right + 1,
          right + 2,
          right + 10,
        }..remove(right);
        final options = [right, ...(wrong.toList()..shuffle(r)).take(3)]
          ..shuffle(r);
        return QuizQuestion('$n × $k = ?', [for (final o in options) '$o'],
            options.indexOf(right), '$n × $k = $right');
      }(),
  ];
}
