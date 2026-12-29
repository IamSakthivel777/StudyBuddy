import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../config/theme.dart';
import '../core/app_state.dart';
import '../core/extras.dart';
import '../shared/owl.dart';
import '../shared/widgets.dart';
import 'quiz.dart';

class TablesScreen extends StatelessWidget {
  const TablesScreen({super.key});

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: const Text('Times tables')),
        body: PageBody(children: [
          const OwlSays('Which table shall we practise? Ten quick questions!'),
          GridView.count(
            crossAxisCount: 3,
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            mainAxisSpacing: 12,
            crossAxisSpacing: 12,
            childAspectRatio: 1.25,
            children: [
              for (var n = 2; n <= 13; n++)
                OutlinedButton(
                  onPressed: () => open(
                      context,
                      QuizScreen(
                          title: 'Table of $n', questions: tableQuiz(n))),
                  child: Text('$n',
                      style: Theme.of(context).textTheme.headlineMedium),
                ),
            ],
          ),
        ]),
      );
}

class BadgesScreen extends ConsumerWidget {
  const BadgesScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final badges = ref.watch(appProvider).badges;
    final won = badges.where((b) => b.won).length;
    final text = Theme.of(context).textTheme;
    return Scaffold(
      appBar: AppBar(title: const Text('Badges')),
      body: PageBody(children: [
        OwlSays('You have $won of ${badges.length} badges.',
            mood: won > 0 ? OwlMood.happy : OwlMood.encouraging),
        for (final b in badges)
          MergeSemantics(
            child: Container(
              margin: const EdgeInsets.only(bottom: 12),
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                  color: b.won ? Palette.marigoldTint : Palette.card,
                  borderRadius: BorderRadius.circular(20)),
              child: Row(children: [
                Icon(
                    b.won
                        ? Icons.workspace_premium_rounded
                        : Icons.lock_outline_rounded,
                    size: 40,
                    color: b.won ? const Color(0xFFD98200) : Palette.inkSoft),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(b.title, style: text.titleMedium),
                        Text(b.won ? 'You did it!' : b.how,
                            style: text.bodyMedium),
                      ]),
                ),
              ]),
            ),
          ),
      ]),
    );
  }
}

class ExamsScreen extends ConsumerWidget {
  const ExamsScreen({super.key});

  Future<void> _add(BuildContext context, AppState app, String subject) async {
    final today = app.now();
    final date = await showDatePicker(
        context: context,
        helpText: '$subject exam date',
        initialDate: today.add(const Duration(days: 7)),
        firstDate: today,
        lastDate: DateTime(today.year + 1, today.month, today.day));
    if (date != null) app.addExam(subject, date);
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final app = ref.watch(appProvider);
    final text = Theme.of(context).textTheme;
    return Scaffold(
      appBar: AppBar(title: const Text('My exams')),
      body: PageBody(children: [
        OwlSays(app.upcomingExams.isEmpty
            ? 'Add your exam and I will count the days with you.'
            : 'A little practice every day is the best way to get ready.'),
        for (final e in app.upcomingExams)
          Container(
            margin: const EdgeInsets.only(bottom: 12),
            padding: const EdgeInsets.fromLTRB(18, 10, 6, 10),
            decoration: BoxDecoration(
                color: Palette.card, borderRadius: BorderRadius.circular(20)),
            child: Row(children: [
              Expanded(
                  child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                    Text(e.subject, style: text.titleMedium),
                    Text(app.daysLeftText(e), style: text.bodyMedium),
                  ])),
              IconButton(
                  constraints:
                      const BoxConstraints(minWidth: 56, minHeight: 56),
                  tooltip: 'Remove ${e.subject} exam',
                  onPressed: () => app.removeExam(e),
                  icon: const Icon(Icons.close_rounded)),
            ]),
          ),
        const SizedBox(height: 12),
        Text('Add an exam', style: text.titleLarge),
        const SizedBox(height: 10),
        for (final s in const [
          'Tamil',
          'English',
          'Maths',
          'Science',
          'Social Science'
        ])
          Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: OutlinedButton.icon(
                onPressed: () => _add(context, app, s),
                icon: const Icon(Icons.add_rounded),
                label: Text(s)),
          ),
      ]),
    );
  }
}
