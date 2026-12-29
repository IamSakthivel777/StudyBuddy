/// Small calculator that checks the AI's sums. Works with exact fractions.
class Frac {
  Frac(int n, [int d = 1])
      : assert(d != 0),
        n = (d < 0 ? -n : n) ~/ _gcd(n, d),
        d = d.abs() ~/ _gcd(n, d);
  final int n, d;

  static int _gcd(int a, int b) {
    final g = a.gcd(b);
    return g == 0 ? 1 : g;
  }

  static Frac? parse(String s) {
    final m = RegExp(r'^(\d{1,9})(?:\.(\d{1,4}))?$')
        .firstMatch(s.replaceAll(',', '').trim());
    if (m == null) return null;
    final places = m[2] ?? '';
    var scale = 1;
    for (var i = 0; i < places.length; i++) {
      scale *= 10;
    }
    return Frac(int.parse('${m[1]}$places'), scale);
  }

  Frac operator +(Frac o) => Frac(n * o.d + o.n * d, d * o.d);
  Frac operator -(Frac o) => Frac(n * o.d - o.n * d, d * o.d);
  Frac operator *(Frac o) => Frac(n * o.n, d * o.d);
  Frac operator /(Frac o) => Frac(n * o.d, d * o.n);

  @override
  bool operator ==(Object other) =>
      other is Frac && n == other.n && d == other.d;
  @override
  int get hashCode => Object.hash(n, d);

  double get value => n / d;

  /// 71, 3/4, or 2.5 when the decimal is short.
  @override
  String toString() => d == 1 ? '$n' : '$n/$d';
}

const _num = r'\d[\d,]*(?:\.\d+)?';
const _op = r'(?:\+|-|\*|/|x(?=\s*\d))';

String _tidy(String s) => s
    .toLowerCase()
    .replaceAll(RegExp('[×✕]'), '*')
    .replaceAll('÷', '/')
    .replaceAll(RegExp('[−–]'), '-')
    .replaceAll(RegExp(r'\b(?:divided by)\b'), '/')
    .replaceAll(RegExp(r'\b(?:times|multiplied by)\b'), '*')
    .replaceAll(RegExp(r'\bplus\b'), '+')
    .replaceAll(RegExp(r'\bminus\b'), '-')
    // Units would hide the sum in "8 cm * 5 cm = 40".
    .replaceAllMapped(
        RegExp(r'(\d)\s*(?:sq(?:uare)?\s+)?(?:cm|mm|km|m|kg|g|ml|l|rupees?|rs|'
            r'met(?:er|re)s?|centimet(?:er|re)s?|pens?|apples?)\b'),
        (m) => m[1]!);

/// Value of a sum such as "2 + 3 * 4", with × and ÷ before + and −.
Frac? _evaluate(String sum) {
  final numbers = <Frac>[];
  final ops = <String>[];
  for (final m in RegExp('($_num)|([+*/x-])').allMatches(sum)) {
    if (m[1] != null) {
      final v = Frac.parse(m[1]!);
      if (v == null) return null;
      numbers.add(v);
    } else {
      ops.add(m[2]! == 'x' ? '*' : m[2]!);
    }
  }
  if (numbers.length != ops.length + 1) return null;
  var total = Frac(0), term = numbers.first;
  var sign = 1;
  Frac signed(Frac f) => Frac(f.n * sign, f.d);
  for (var i = 0; i < ops.length; i++) {
    final b = numbers[i + 1];
    switch (ops[i]) {
      case '*':
        term = term * b;
      case '/':
        if (b.n == 0) return null;
        term = term / b;
      default:
        total = total + signed(term);
        sign = ops[i] == '+' ? 1 : -1;
        term = b;
    }
  }
  return total + signed(term);
}

final _wholeSum =
    RegExp('^(?:what is|what\'s|find|solve|calculate|how much is)?\\s*'
        '($_num(?:\\s*$_op\\s*$_num)+)\\s*(?:=|equals)?\\s*\\??\$');
final _percent = RegExp('($_num)\\s*(?:%|per\\s?cent)\\s*(?:of)\\s*($_num)');

/// The exact answer when the whole question is one sum, otherwise null.
Frac? solve(String question) {
  final q = _tidy(question).trim();
  final p =
      RegExp('^(?:what is|find|calculate)?\\s*${_percent.pattern}\\s*\\??\$')
          .firstMatch(q);
  if (p != null) {
    final a = Frac.parse(p[1]!), b = Frac.parse(p[2]!);
    return a == null || b == null ? null : a * b / Frac(100);
  }
  final m = _wholeSum.firstMatch(q);
  return m == null ? null : _evaluate(m[1]!);
}

/// Looks for sums like "3 + 4 = 8" in [text]. False if any of them is wrong.
bool sumsAreRight(String text) {
  final t = _tidy(text);
  // Not after a letter or another operator: "x + 3 + 4 = 10" is algebra.
  final equations = RegExp(
      '(?<![\\w.)]\\s*[-+*/]\\s*)(?<![\\w.,])($_num(?:\\s*$_op\\s*$_num)+)'
      '\\s*(?:=|equals|is equal to)\\s*($_num(?:\\s*/\\s*$_num)?)(?![\\w%])');
  for (final m in equations.allMatches(t)) {
    final left = _evaluate(m[1]!), right = _evaluate(m[2]!);
    // Rounded decimals such as 10 / 3 = 3.33 are fine.
    if (left != null &&
        right != null &&
        (left.value - right.value).abs() > 0.01) {
      return false;
    }
  }
  for (final m in RegExp('${_percent.pattern}\\s*(?:=|is|equals)\\s*($_num)')
      .allMatches(t)) {
    final a = Frac.parse(m[1]!), b = Frac.parse(m[2]!), c = Frac.parse(m[3]!);
    if (a != null &&
        b != null &&
        c != null &&
        (a.value * b.value / 100 - c.value).abs() > 0.01) {
      return false;
    }
  }
  return true;
}

/// True if [text] states [answer], as a whole number, fraction or decimal.
bool mentions(String text, Frac answer) {
  final t = _tidy(text).replaceAll(',', '');
  return RegExp('\\d+(?:\\.\\d+)?(?:\\s*/\\s*\\d+)?').allMatches(t).any((m) {
    final v = _evaluate(m[0]!);
    return v != null && (v.value - answer.value).abs() < 0.01;
  });
}

/// Whether [question] is a sum to work out.
bool looksLikeSum(String question) =>
    solve(question) != null ||
    RegExp(r'\bsolve\b|=').hasMatch(question.toLowerCase()) ||
    RegExp(r'\d+').allMatches(question).length >= 2;
