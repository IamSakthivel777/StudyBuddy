import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../config/theme.dart';
import '../core/general_knowledge.dart';
import 'owl.dart';

/// Shown while the AI works: the owl thinks, stars fly round it, and after a
/// few seconds there is something to read.
class Thinking extends StatefulWidget {
  const Thinking({super.key});
  @override
  State<Thinking> createState() => _ThinkingState();
}

class _ThinkingState extends State<Thinking>
    with SingleTickerProviderStateMixin {
  static const _steps = [
    'Reading your question...',
    'Thinking hard...',
    'Writing your answer...',
    'Almost there...',
  ];
  late final _c =
      AnimationController(vsync: this, duration: const Duration(seconds: 4));
  final _fact = randomFact();
  late final Timer _timer;
  int _seconds = 0;

  @override
  void initState() {
    super.initState();
    _timer = Timer.periodic(
        const Duration(seconds: 1), (_) => setState(() => _seconds++));
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    MediaQuery.disableAnimationsOf(context) ? _c.stop() : _c.repeat();
  }

  @override
  void dispose() {
    _timer.cancel();
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final step = _steps[math.min(_seconds ~/ 3, _steps.length - 1)];
    return Column(children: [
      const SizedBox(height: 8),
      ExcludeSemantics(
        child: SizedBox(
          width: 230,
          height: 210,
          child: AnimatedBuilder(
            animation: _c,
            child: const Owl(mood: OwlMood.thinking, size: 124),
            builder: (_, owl) => Stack(alignment: Alignment.center, children: [
              for (var i = 0; i < 3; i++) _ring((_c.value * 2 + i / 3) % 1),
              Transform.translate(
                  offset: Offset(0, math.sin(_c.value * 4 * math.pi) * 6),
                  child: owl),
              for (var i = 0; i < 6; i++) _star(i),
            ]),
          ),
        ),
      ),
      Semantics(
        liveRegion: true,
        child: AnimatedSwitcher(
            duration: const Duration(milliseconds: 300),
            child: Text(step, key: ValueKey(step), style: text.titleLarge)),
      ),
      const SizedBox(height: 18),
      if (_seconds >= 5)
        Container(
          width: double.infinity,
          padding: const EdgeInsets.all(18),
          decoration: BoxDecoration(
              color: Palette.marigoldTint,
              borderRadius: BorderRadius.circular(22)),
          child:
              Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text('Did you know?', style: text.titleMedium),
            const SizedBox(height: 4),
            Text(_fact, style: text.bodyLarge),
          ]),
        ),
    ]);
  }

  Widget _ring(double t) => Container(
        width: 110 + 100 * t,
        height: 110 + 100 * t,
        decoration: BoxDecoration(
            shape: BoxShape.circle,
            border: Border.all(
                width: 3,
                color: Palette.sky.withValues(alpha: 0.35 * (1 - t)))),
      );

  Widget _star(int i) {
    final a = (_c.value + i / 6) * 2 * math.pi;
    final size = 20 + 8 * math.sin(a * 2 + i);
    return Transform.translate(
      offset: Offset(math.cos(a) * 100, math.sin(a) * 86),
      child: Icon(Icons.star_rounded,
          size: size,
          color: const [Palette.marigold, Palette.sky, Palette.coral][i % 3]),
    );
  }
}

/// Moving bars for listening and speaking.
class SoundWave extends StatefulWidget {
  const SoundWave({super.key, required this.active, this.color = Palette.sky});
  final bool active;
  final Color color;
  @override
  State<SoundWave> createState() => _SoundWaveState();
}

class _SoundWaveState extends State<SoundWave>
    with SingleTickerProviderStateMixin {
  late final _c = AnimationController(
      vsync: this, duration: const Duration(milliseconds: 900));

  void _sync() => widget.active && !MediaQuery.disableAnimationsOf(context)
      ? _c.repeat()
      : _c.stop();

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _sync();
  }

  @override
  void didUpdateWidget(SoundWave old) {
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
        child: SizedBox(
          height: 72,
          child: AnimatedBuilder(
            animation: _c,
            builder: (_, __) => Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                for (var i = 0; i < 9; i++)
                  Container(
                    width: 10,
                    height: widget.active
                        ? 14 +
                            54 *
                                math.sin(_c.value * math.pi * 2 + i * 1.3).abs()
                        : 10,
                    margin: const EdgeInsets.symmetric(horizontal: 4),
                    decoration: BoxDecoration(
                        color: widget.color,
                        borderRadius: BorderRadius.circular(5)),
                  ),
              ],
            ),
          ),
        ),
      );
}
