import 'dart:math' as math;
import 'package:flutter/material.dart';

import '../config/theme.dart';

enum OwlMood { idle, thinking, happy, encouraging }

/// The Study Buddy logo: an owl made from an open book.
class Owl extends StatefulWidget {
  const Owl({super.key, this.mood = OwlMood.idle, this.size = 110});
  final OwlMood mood;
  final double size;

  @override
  State<Owl> createState() => _OwlState();
}

class _OwlState extends State<Owl> with SingleTickerProviderStateMixin {
  late final _c = AnimationController(
      vsync: this, duration: const Duration(milliseconds: 1400));

  void _sync() {
    final move = widget.mood == OwlMood.thinking &&
        !MediaQuery.disableAnimationsOf(context);
    if (move && !_c.isAnimating) _c.repeat();
    if (!move) _c.reset();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _sync();
  }

  @override
  void didUpdateWidget(Owl old) {
    super.didUpdateWidget(old);
    _sync();
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => ExcludeSemantics(
        child: AnimatedBuilder(
          animation: _c,
          builder: (_, __) => Transform.rotate(
            angle: math.sin(_c.value * 2 * math.pi) * 0.06,
            child: CustomPaint(
                size: Size.square(widget.size),
                painter: OwlPainter(mood: widget.mood)),
          ),
        ),
      );
}

class OwlPainter extends CustomPainter {
  const OwlPainter({this.mood = OwlMood.idle, this.open = 1, this.eyes = 1});
  final OwlMood mood;

  /// How far the book is open, and how far the face has popped in (0 to 1).
  final double open, eyes;

  static const _face = Color(0xFF14213F);

  @override
  void paint(Canvas canvas, Size size) {
    canvas.scale(size.width / 100);
    Paint fill(Color c) => Paint()..color = c;
    Paint line(Color c, double w) => Paint()
      ..color = c
      ..style = PaintingStyle.stroke
      ..strokeWidth = w
      ..strokeCap = StrokeCap.round;

    for (final side in [1.0, -1.0]) {
      canvas
        ..save()
        ..translate(50, 0)
        ..scale(side * open, 1)
        ..translate(-50, 0)
        ..drawPath(
            Path()
              ..moveTo(50, 33)
              ..quadraticBezierTo(32, 13, 9, 18)
              ..lineTo(9, 74)
              ..quadraticBezierTo(32, 69, 50, 85)
              ..close(),
            fill(side > 0 ? Palette.sky : const Color(0xFF1D4487)))
        ..drawPath(
            Path()
              ..moveTo(16, 64)
              ..quadraticBezierTo(33, 62, 45, 71),
            line(Colors.white.withValues(alpha: 0.55), 3))
        ..restore();
    }
    if (eyes <= 0) return;
    for (final x in [31.0, 69.0]) {
      canvas
        ..save()
        ..translate(x, 44)
        ..scale(eyes)
        ..drawCircle(Offset.zero, 14, fill(Colors.white));
      final wink = mood == OwlMood.encouraging && x > 50;
      if (mood == OwlMood.happy || wink) {
        canvas.drawArc(
            Rect.fromCenter(center: const Offset(0, 3), width: 15, height: 13),
            math.pi,
            math.pi,
            false,
            line(_face, 4));
      } else {
        final look = mood == OwlMood.thinking
            ? const Offset(4, -5)
            : Offset(x < 50 ? 2 : -2, 1);
        canvas
          ..drawCircle(look, 7, fill(_face))
          ..drawCircle(look + const Offset(2.5, -3), 2.3, fill(Colors.white));
      }
      canvas.restore();
    }
    canvas
      ..translate(50, 58)
      ..scale(eyes)
      ..drawPath(
          Path()
            ..moveTo(-7, -4)
            ..lineTo(7, -4)
            ..lineTo(0, 8)
            ..close(),
          fill(Palette.marigold));
  }

  @override
  bool shouldRepaint(OwlPainter old) =>
      old.mood != mood || old.open != open || old.eyes != eyes;
}

/// The logo on its yellow tile, as in the app icon.
class LogoTile extends StatelessWidget {
  const LogoTile({super.key, this.size = 40, this.open = 1, this.eyes = 1});
  final double size, open, eyes;

  @override
  Widget build(BuildContext context) => ExcludeSemantics(
        child: Container(
          width: size,
          height: size,
          alignment: Alignment.center,
          decoration: BoxDecoration(
              color: Palette.marigold,
              borderRadius: BorderRadius.circular(size * 0.24)),
          child: CustomPaint(
              size: Size.square(size * 0.82),
              painter: OwlPainter(open: open, eyes: eyes)),
        ),
      );
}
