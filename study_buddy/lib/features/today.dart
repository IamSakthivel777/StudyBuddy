import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../config/theme.dart';
import '../core/app_state.dart';
import '../core/kural.dart';
import '../shared/owl.dart';
import '../shared/widgets.dart';
import 'quiz.dart';

/// One Thirukkural and one general knowledge question each day.
class TodayScreen extends ConsumerWidget {
  const TodayScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final app = ref.watch(appProvider);
    final text = Theme.of(context).textTheme;
    final q = app.dailyQuestion;
    final picked = app.dailyPick;
    return Scaffold(
      appBar: AppBar(title: const Text('Today')),
      body: PageBody(children: [
        Text('Thirukkural', style: text.titleLarge),
        const SizedBox(height: 10),
        KuralCard(app.dailyKural),
        const SizedBox(height: 10),
        OutlinedButton(
            onPressed: () => open(context, const KuralsScreen()),
            child: const Text('See all kurals')),
        const SizedBox(height: 28),
        Text('General knowledge', style: text.titleLarge),
        const SizedBox(height: 10),
        Text(q.text, style: text.headlineMedium),
        const SizedBox(height: 16),
        AnswerOptions(question: q, picked: picked, onPick: app.answerDaily),
        if (picked == null)
          Text('One star for the right answer!', style: text.bodyMedium)
        else ...[
          const SizedBox(height: 8),
          OwlSays(
              '${picked == q.answer ? 'Yes! One star for you.' : 'Not quite.'} '
              '${q.why} Come back tomorrow for a new one!',
              mood: picked == q.answer ? OwlMood.happy : OwlMood.encouraging),
        ],
      ]),
    );
  }
}

class KuralCard extends ConsumerWidget {
  const KuralCard(this.kural, {super.key});
  final Kural kural;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final app = ref.watch(appProvider);
    final text = Theme.of(context).textTheme;
    final title = 'Thirukkural ${kural.number}';
    final note = '${kural.tamil}\n\n${kural.meaning}';
    final saved = app.isSaved(title, note);
    return Container(
      padding: const EdgeInsets.fromLTRB(18, 18, 18, 8),
      decoration: BoxDecoration(
          color: Palette.card, borderRadius: BorderRadius.circular(22)),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text('Kural ${kural.number}',
            style: text.bodyMedium!.copyWith(color: Palette.inkSoft)),
        const SizedBox(height: 8),
        Text(kural.tamil, style: text.titleLarge!.copyWith(height: 1.5)),
        const SizedBox(height: 12),
        Text(kural.meaning, style: text.bodyLarge),
        TextButton.icon(
            onPressed:
                saved ? null : () => app.saveAnswer(title, note, 'Thirukkural'),
            icon:
                Icon(saved ? Icons.check_rounded : Icons.bookmark_add_outlined),
            label: Text(saved ? 'Saved in My notes' : 'Save to My notes')),
      ]),
    );
  }
}

class KuralsScreen extends StatelessWidget {
  const KuralsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final all = [...kurals]..sort((a, b) => a.number.compareTo(b.number));
    return Scaffold(
      appBar: AppBar(title: const Text('Thirukkural')),
      body: SafeArea(
        child: ListView.separated(
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 20),
          itemCount: all.length,
          separatorBuilder: (_, __) => const SizedBox(height: 12),
          itemBuilder: (_, i) => KuralCard(all[i]),
        ),
      ),
    );
  }
}
