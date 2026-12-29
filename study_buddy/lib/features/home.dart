import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../config/theme.dart';
import '../core/app_state.dart';
import '../shared/owl.dart';
import '../shared/widgets.dart';
import 'ask.dart';
import 'children.dart';
import 'extras.dart';
import 'flashcards.dart';
import 'games.dart';
import 'notes.dart';
import 'parent.dart';
import 'quiz.dart';
import 'today.dart';

class HomeScreen extends ConsumerWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final app = ref.watch(appProvider);
    final exam = app.upcomingExams.firstOrNull;
    final due = app.dueCards.length;
    final hello = app.name.isEmpty ? 'Hello!' : 'Hello, ${app.name}!';
    return Scaffold(
      appBar: AppBar(
        automaticallyImplyLeading: false,
        titleSpacing: 20,
        title: FittedBox(
            fit: BoxFit.scaleDown,
            child: Row(children: [
              const LogoTile(),
              const SizedBox(width: 14),
              _Count(Icons.star_rounded, app.stars, 'stars'),
              const SizedBox(width: 18),
              _Count(Icons.local_fire_department_rounded, app.streak,
                  'day streak'),
            ])),
        actions: [
          IconButton(
              constraints: const BoxConstraints(minWidth: 56, minHeight: 56),
              tooltip: 'Change child',
              onPressed: () => open(context, const ChildrenScreen()),
              icon: const Icon(Icons.switch_account_rounded)),
          IconButton(
              constraints: const BoxConstraints(minWidth: 56, minHeight: 56),
              tooltip: 'Parents',
              onPressed: () => open(context, const ParentGate()),
              icon: const Icon(Icons.lock_outline_rounded)),
          const SizedBox(width: 8),
        ],
      ),
      body: PageBody(children: [
        OwlSays('$hello Ask me anything!', big: true),
        _Goal(done: app.questionsToday, goal: AppState.dailyGoal),
        const SizedBox(height: 12),
        _Link(
            Icons.wb_sunny_rounded,
            'Kural and GK for today',
            app.dailyPick == null ? 'New' : 'Done',
            () => open(context, const TodayScreen())),
        const SizedBox(height: 12),
        _Tile(
            title: 'Ask AI by voice',
            subtitle: 'Talk to me and hear the answer',
            icon: Icons.mic_rounded,
            color: Palette.marigold,
            onColor: Palette.ink,
            tall: true,
            onTap: () => open(context, const VoiceScreen())),
        const SizedBox(height: 12),
        IntrinsicHeight(
            child:
                Row(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          Expanded(
              child: _Tile(
                  title: 'Take a photo',
                  icon: Icons.photo_camera_rounded,
                  color: Palette.sky,
                  onTap: () => open(context, const PhotoScreen()))),
          const SizedBox(width: 12),
          Expanded(
              child: _Tile(
                  title: 'Type it',
                  icon: Icons.keyboard_rounded,
                  color: Palette.ink,
                  onTap: () => open(context, const ReviewScreen()))),
        ])),
        const SizedBox(height: 12),
        IntrinsicHeight(
            child:
                Row(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          Expanded(
              child: _Tile(
                  title: 'Quiz',
                  icon: Icons.emoji_events_rounded,
                  color: Palette.leaf,
                  onTap: () => open(context, const QuizPicker()))),
          const SizedBox(width: 12),
          Expanded(
              child: _Tile(
                  title: 'Cards',
                  subtitle: due > 0 ? '$due to review' : null,
                  icon: Icons.style_rounded,
                  color: Palette.coral,
                  onTap: () => open(context, const FlashcardsScreen()))),
        ])),
        const SizedBox(height: 12),
        _Link(
            Icons.menu_book_rounded,
            'My notes',
            app.savedAnswers.isEmpty ? null : '${app.savedAnswers.length}',
            () => open(context, const NotesScreen())),
        const SizedBox(height: 16),
        _Link(Icons.sports_esports_rounded, 'Games', '7 to play',
            () => open(context, const GamesScreen())),
        const SizedBox(height: 16),
        Text('More to do', style: Theme.of(context).textTheme.titleLarge),
        const SizedBox(height: 10),
        _Link(Icons.grid_view_rounded, 'Times tables', null,
            () => open(context, const TablesScreen())),
        const SizedBox(height: 10),
        _Link(
            Icons.workspace_premium_outlined,
            'Badges',
            '${app.badges.where((b) => b.won).length}/${app.badges.length}',
            () => open(context, const BadgesScreen())),
        const SizedBox(height: 10),
        _Link(
            Icons.event_rounded,
            exam == null ? 'My exams' : '${exam.subject} exam',
            exam == null ? null : app.daysLeftText(exam),
            () => open(context, const ExamsScreen())),
      ]),
    );
  }
}

class _Count extends StatelessWidget {
  const _Count(this.icon, this.value, this.label);
  final IconData icon;
  final int value;
  final String label;

  @override
  Widget build(BuildContext context) => Semantics(
        label: '$value $label',
        excludeSemantics: true,
        child: Row(children: [
          Icon(icon, color: const Color(0xFFD98200), size: 30),
          const SizedBox(width: 4),
          Text('$value'),
        ]),
      );
}

class _Tile extends StatelessWidget {
  const _Tile(
      {required this.title,
      required this.icon,
      required this.color,
      required this.onTap,
      this.subtitle,
      this.onColor = Colors.white,
      this.tall = false});
  final String title;
  final String? subtitle;
  final IconData icon;
  final Color color, onColor;
  final VoidCallback onTap;
  final bool tall;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final label = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(title, style: text.titleLarge!.copyWith(color: onColor)),
        if (subtitle != null)
          Text(subtitle!, style: text.bodyMedium!.copyWith(color: onColor)),
      ],
    );
    return Material(
      color: color,
      borderRadius: BorderRadius.circular(24),
      child: InkWell(
        borderRadius: BorderRadius.circular(24),
        onTap: onTap,
        child: ConstrainedBox(
          constraints: BoxConstraints(minHeight: tall ? 128 : 124),
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: tall
                ? Row(children: [
                    Expanded(child: label),
                    Icon(icon, size: 72, color: onColor),
                  ])
                : Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                        Icon(icon, size: 40, color: onColor),
                        const SizedBox(height: 10),
                        label,
                      ]),
          ),
        ),
      ),
    );
  }
}

class _Goal extends StatelessWidget {
  const _Goal({required this.done, required this.goal});
  final int done, goal;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme.titleMedium;
    return MergeSemantics(
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
            color: Palette.card, borderRadius: BorderRadius.circular(22)),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(
              done >= goal
                  ? "Today's goal done! Well done."
                  : "Today's goal: $done of $goal questions",
              style: text),
          const SizedBox(height: 10),
          Row(children: [
            for (var i = 0; i < goal; i++)
              Expanded(
                child: Container(
                  height: 14,
                  margin: EdgeInsets.only(right: i + 1 < goal ? 6 : 0),
                  decoration: BoxDecoration(
                      color: i < done ? Palette.leaf : Palette.line,
                      borderRadius: BorderRadius.circular(7)),
                ),
              ),
          ]),
        ]),
      ),
    );
  }
}

class _Link extends StatelessWidget {
  const _Link(this.icon, this.title, this.note, this.onTap);
  final IconData icon;
  final String title;
  final String? note;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return Material(
      color: Palette.card,
      borderRadius: BorderRadius.circular(20),
      child: InkWell(
        borderRadius: BorderRadius.circular(20),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Row(children: [
            Icon(icon, color: Palette.sky, size: 30),
            const SizedBox(width: 14),
            Expanded(child: Text(title, style: text.titleMedium)),
            if (note != null)
              ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 140),
                  child: Text(note!,
                      textAlign: TextAlign.end, style: text.bodyMedium)),
            const Icon(Icons.chevron_right_rounded,
                color: Palette.sky, size: 28),
          ]),
        ),
      ),
    );
  }
}
