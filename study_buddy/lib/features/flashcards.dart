import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../config/theme.dart';
import '../core/app_state.dart';
import '../core/topics.dart';
import '../shared/owl.dart';
import '../shared/widgets.dart';

class FlashcardsScreen extends ConsumerStatefulWidget {
  const FlashcardsScreen({super.key});
  @override
  ConsumerState<FlashcardsScreen> createState() => _FlashcardsScreenState();
}

class _FlashcardsScreenState extends ConsumerState<FlashcardsScreen> {
  late List<Flashcard> _queue = ref.read(appProvider).dueCards;
  bool _flipped = false;

  void _answer(bool known) {
    final card = _queue.first;
    ref.read(appProvider).reviewCard(card, known: known);
    setState(() {
      // A card the child did not know comes round again at the end.
      _queue = [..._queue.skip(1), if (!known) card];
      _flipped = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    final app = ref.watch(appProvider);
    final text = Theme.of(context).textTheme;
    if (_queue.isEmpty) {
      final empty = app.cards.isEmpty;
      return Scaffold(
        appBar: AppBar(title: const Text('Cards')),
        body: PageBody(children: [
          OwlSays(
              empty
                  ? 'You have no cards yet. Add a set to begin.'
                  : 'All done for today! Your cards will come back when it is '
                      'time to practise.',
              mood: empty ? OwlMood.idle : OwlMood.happy),
          for (final t in topics)
            if (!app.hasCards(t))
              Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: OutlinedButton.icon(
                    onPressed: () {
                      app.saveCards(t);
                      setState(() => _queue = app.dueCards);
                    },
                    icon: const Icon(Icons.add_rounded),
                    label: Text('Add ${t.title}')),
              ),
        ]),
      );
    }

    final card = _queue.first;
    return Scaffold(
      appBar: AppBar(title: Text('Cards: ${_queue.length} left')),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 16),
          child: Column(children: [
            Expanded(
              child: Semantics(
                button: true,
                hint: 'Turns the card over',
                child: GestureDetector(
                  key: const Key('flashcard'),
                  onTap: () => setState(() => _flipped = !_flipped),
                  child: AnimatedSwitcher(
                    duration: MediaQuery.disableAnimationsOf(context)
                        ? Duration.zero
                        : const Duration(milliseconds: 220),
                    transitionBuilder: (child, a) => AnimatedBuilder(
                      animation: a,
                      child: child,
                      builder: (_, c) =>
                          Transform.scale(scaleX: a.value, scaleY: 1, child: c),
                    ),
                    child: Container(
                      key: ValueKey((card, _flipped)),
                      width: double.infinity,
                      padding: const EdgeInsets.all(26),
                      decoration: BoxDecoration(
                          color: _flipped ? Palette.marigoldTint : Palette.card,
                          border: Border.all(
                              color: _flipped ? Palette.marigold : Palette.line,
                              width: 3),
                          borderRadius: BorderRadius.circular(28)),
                      child: Column(children: [
                        Text(card.topic,
                            style: text.bodyMedium!
                                .copyWith(color: Palette.inkSoft)),
                        Expanded(
                          child: Center(
                            child: SingleChildScrollView(
                              child: Text(_flipped ? card.back : card.front,
                                  textAlign: TextAlign.center,
                                  style: text.headlineMedium),
                            ),
                          ),
                        ),
                        if (!_flipped)
                          Text('Tap to turn over', style: text.bodyMedium),
                      ]),
                    ),
                  ),
                ),
              ),
            ),
            const SizedBox(height: 16),
            if (_flipped)
              Row(children: [
                Expanded(
                    child: OutlinedButton(
                        onPressed: () => _answer(false),
                        child: const Text('Not yet'))),
                const SizedBox(width: 12),
                Expanded(
                    child: FilledButton(
                        style: FilledButton.styleFrom(
                            backgroundColor: Palette.leaf),
                        onPressed: () => _answer(true),
                        child: const Text('I knew it'))),
              ])
            else
              const SizedBox(height: 58),
          ]),
        ),
      ),
    );
  }
}
