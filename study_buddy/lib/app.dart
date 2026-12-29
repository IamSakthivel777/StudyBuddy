import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'config/theme.dart';
import 'core/app_state.dart';
import 'features/home.dart';
import 'features/onboarding.dart';
import 'features/splash.dart';

class StudyBuddyApp extends ConsumerStatefulWidget {
  const StudyBuddyApp({super.key});

  @override
  ConsumerState<StudyBuddyApp> createState() => _StudyBuddyAppState();
}

class _StudyBuddyAppState extends ConsumerState<StudyBuddyApp> {
  bool _opening = true;

  @override
  Widget build(BuildContext context) {
    final onboarded = ref.watch(appProvider.select((s) => s.onboarded));
    return MaterialApp(
      title: 'Study Buddy AI',
      debugShowCheckedModeBanner: false,
      theme: buildTheme(),
      // Keeps the phone layout when previewed in a wide browser window.
      builder: (_, child) => ColoredBox(
        color: Palette.line,
        child: Center(
          child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 480), child: child),
        ),
      ),
      home: _opening
          ? SplashScreen(onDone: () => setState(() => _opening = false))
          : onboarded
              ? const HomeScreen()
              : const OnboardingScreen(),
    );
  }
}
