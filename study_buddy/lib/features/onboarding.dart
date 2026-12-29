import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/app_state.dart';
import '../core/brain.dart';
import '../shared/owl.dart';
import '../shared/widgets.dart';
import 'brain.dart';

class OnboardingScreen extends ConsumerStatefulWidget {
  const OnboardingScreen({super.key});
  @override
  ConsumerState<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends ConsumerState<OnboardingScreen> {
  final _name = TextEditingController();
  int _step = 0;
  int _class = 6;

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  void _finish() => ref.read(appProvider).finishOnboarding(_name.text, _class);

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final brain = ref.watch(brainProvider).state;
    final done = brain == BrainState.none || brain == BrainState.ready;
    return PopScope(
      canPop: _step == 0,
      onPopInvokedWithResult: (popped, _) {
        if (!popped) setState(() => _step--);
      },
      child: Scaffold(
        body: switch (_step) {
          0 => PageBody(
              bottom: FilledButton(
                  onPressed: () => setState(() => _step = 1),
                  child: const Text("Let's start")),
              children: [
                const SizedBox(height: 56),
                const Center(child: Owl(mood: OwlMood.happy, size: 220)),
                const SizedBox(height: 28),
                Text("Vanakkam! I'm Study Buddy AI.",
                    textAlign: TextAlign.center, style: text.headlineMedium),
                const SizedBox(height: 12),
                Text(
                    'Ask me anything by voice, photo or typing. I answer with AI, '
                    'on this phone.',
                    textAlign: TextAlign.center,
                    style: text.bodyLarge),
              ],
            ),
          1 => PageBody(
              bottom: FilledButton(
                  onPressed: () => done ? _finish() : setState(() => _step = 2),
                  child: Text(done ? 'Open Study Buddy' : 'Next')),
              children: [
                const SizedBox(height: 12),
                const OwlSays('Who will I be studying with?'),
                Text("Child's name (you can skip this)",
                    style: text.titleMedium),
                const SizedBox(height: 8),
                TextField(
                    controller: _name,
                    maxLength: 20,
                    textCapitalization: TextCapitalization.words,
                    style: text.bodyLarge,
                    decoration: const InputDecoration(
                        labelText: 'Name', counterText: '')),
                const SizedBox(height: 24),
                Text('Class', style: text.titleMedium),
                const SizedBox(height: 10),
                ClassPicker(
                    value: _class,
                    onChanged: (c) => setState(() => _class = c)),
              ],
            ),
          _ => PageBody(
              bottom: done
                  ? FilledButton(
                      onPressed: _finish, child: const Text('Open Study Buddy'))
                  // Games, kurals and notes work without the AI.
                  : TextButton(
                      onPressed: _finish,
                      child: Text(brain == BrainState.missing
                          ? 'Do this later'
                          : 'Play while it downloads')),
              children: [
                const SizedBox(height: 12),
                OwlSays(
                    done
                        ? "I'm ready! Let's learn something."
                        : 'I need to download my brain once. After that I work '
                            'without internet.',
                    mood: done
                        ? OwlMood.happy
                        : brain == BrainState.missing
                            ? OwlMood.idle
                            : OwlMood.thinking),
                Text('For parents', style: text.titleMedium),
                const SizedBox(height: 4),
                const BrainPanel(),
              ],
            ),
        },
      ),
    );
  }
}
