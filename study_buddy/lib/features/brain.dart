import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../config/theme.dart';
import '../core/brain.dart';

/// Download, progress and errors for the AI model. For parents.
class BrainPanel extends ConsumerWidget {
  const BrainPanel({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final brain = ref.watch(brainProvider);
    final text = Theme.of(context).textTheme;
    final percent = (brain.progress * 100).floor();
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      Text(
          switch (brain.state) {
            BrainState.ready =>
              'The AI is on this phone and works without internet.',
            BrainState.checking => 'Checking the file. This can take a minute.',
            _ => 'The download is about 1.1 GB. Please use Wi-Fi, keep the '
                'phone charged and leave this app open.',
          },
          style: text.bodyLarge),
      if (brain.error != null) ...[
        const SizedBox(height: 10),
        Text(brain.error!,
            style: text.bodyLarge!.copyWith(color: Palette.coral)),
      ],
      const SizedBox(height: 14),
      if (brain.state == BrainState.missing)
        FilledButton.icon(
            onPressed: brain.download,
            icon: const Icon(Icons.download_rounded),
            label: Text(brain.error == null ? 'Download the AI' : 'Try again')),
      if (brain.state == BrainState.downloading ||
          brain.state == BrainState.checking) ...[
        ClipRRect(
          borderRadius: BorderRadius.circular(12),
          child: LinearProgressIndicator(
              value: brain.state == BrainState.checking ? null : brain.progress,
              minHeight: 22,
              semanticsLabel: 'Download progress',
              backgroundColor: Palette.card,
              color: Palette.leaf),
        ),
        if (brain.state == BrainState.downloading) ...[
          const SizedBox(height: 6),
          Text('$percent%', style: text.titleMedium),
        ],
      ],
    ]);
  }
}
