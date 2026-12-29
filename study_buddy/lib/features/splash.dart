import 'package:flutter/material.dart';

import '../shared/owl.dart';

/// Opening animation: the book opens, becomes the owl, and the name appears.
class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key, required this.onDone});
  final VoidCallback onDone;
  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen>
    with SingleTickerProviderStateMixin {
  late final _c = AnimationController(
      vsync: this, duration: const Duration(milliseconds: 2200))
    ..addStatusListener((s) {
      if (s == AnimationStatus.completed) widget.onDone();
    });

  double _part(double from, double to, Curve curve) =>
      curve.transform(((_c.value - from) / (to - from)).clamp(0, 1));

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_c.isAnimating || _c.isCompleted) return;
    // With animations turned off, show the finished logo and move on.
    _c.forward(from: MediaQuery.disableAnimationsOf(context) ? 0.75 : 0);
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        body: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: widget.onDone,
          child: Center(
            child: AnimatedBuilder(
              animation: _c,
              builder: (_, __) {
                final name = _part(0.48, 0.68, Curves.easeOutCubic);
                return Column(mainAxisSize: MainAxisSize.min, children: [
                  Transform.scale(
                    scale: _part(0, 0.2, Curves.easeOutBack),
                    child: LogoTile(
                        size: 190,
                        open: _part(0.12, 0.4, Curves.easeOutBack),
                        eyes: _part(0.34, 0.5, Curves.easeOutBack)),
                  ),
                  const SizedBox(height: 24),
                  Opacity(
                    opacity: name,
                    child: Transform.translate(
                      offset: Offset(0, 24 * (1 - name)),
                      child: Column(children: [
                        Text('Study Buddy AI',
                            style: Theme.of(context)
                                .textTheme
                                .headlineMedium!
                                .copyWith(fontSize: 42)),
                        Text('Your AI-powered study friend',
                            style: Theme.of(context).textTheme.bodyLarge),
                      ]),
                    ),
                  ),
                ]);
              },
            ),
          ),
        ),
      );
}
