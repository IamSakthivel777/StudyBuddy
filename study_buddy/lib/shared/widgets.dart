import 'package:flutter/material.dart';

import '../config/theme.dart';
import 'owl.dart';

/// The owl saying something. Text for children always appears this way.
class OwlSays extends StatelessWidget {
  const OwlSays(this.text,
      {super.key, this.mood = OwlMood.idle, this.big = false});
  final String text;
  final OwlMood mood;
  final bool big;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(bottom: 14),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            Owl(mood: mood, size: big ? 116 : 84),
            const SizedBox(width: 4),
            Expanded(
              child: Padding(
                padding: const EdgeInsets.only(bottom: 18),
                child: Bubble(
                  child: Text(text,
                      style: big
                          ? Theme.of(context).textTheme.titleLarge
                          : Theme.of(context).textTheme.bodyLarge),
                ),
              ),
            ),
          ],
        ),
      );
}

class Bubble extends StatelessWidget {
  const Bubble({super.key, required this.child});
  final Widget child;

  @override
  Widget build(BuildContext context) => Container(
        width: double.infinity,
        padding: const EdgeInsets.all(18),
        decoration: const BoxDecoration(
          color: Palette.card,
          borderRadius: BorderRadius.only(
            topLeft: Radius.circular(24),
            topRight: Radius.circular(24),
            bottomRight: Radius.circular(24),
            bottomLeft: Radius.circular(4),
          ),
        ),
        child: child,
      );
}

/// Tells testers which parts are samples.
class PreviewNote extends StatelessWidget {
  const PreviewNote(this.text, {super.key});
  final String text;

  @override
  Widget build(BuildContext context) => Container(
        width: double.infinity,
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        decoration: BoxDecoration(
            color: Palette.marigoldTint,
            borderRadius: BorderRadius.circular(14)),
        child: Text('Preview: $text',
            style: Theme.of(context).textTheme.bodyMedium),
      );
}

class ClassPicker extends StatelessWidget {
  const ClassPicker({super.key, required this.value, required this.onChanged});
  final int value;
  final ValueChanged<int> onChanged;

  @override
  Widget build(BuildContext context) => GridView.count(
        crossAxisCount: 4,
        shrinkWrap: true,
        physics: const NeverScrollableScrollPhysics(),
        mainAxisSpacing: 10,
        crossAxisSpacing: 10,
        childAspectRatio: 1.2,
        children: [
          for (var c = 1; c <= 8; c++)
            Semantics(
              label: 'Class $c',
              button: true,
              selected: c == value,
              excludeSemantics: true,
              onTap: () => onChanged(c),
              child: Material(
                color: c == value ? Palette.sky : Palette.card,
                borderRadius: BorderRadius.circular(18),
                child: InkWell(
                  key: Key('class-$c'),
                  borderRadius: BorderRadius.circular(18),
                  onTap: () => onChanged(c),
                  child: Center(
                    child: Text('$c',
                        style: Theme.of(context).textTheme.titleLarge!.copyWith(
                            color: c == value ? Colors.white : Palette.ink)),
                  ),
                ),
              ),
            ),
        ],
      );
}

/// Scrollable page body with an optional button area fixed at the bottom.
class PageBody extends StatelessWidget {
  const PageBody({super.key, required this.children, this.bottom});
  final List<Widget> children;
  final Widget? bottom;

  @override
  Widget build(BuildContext context) => SafeArea(
        child: Column(children: [
          Expanded(
            child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(20, 8, 20, 20),
                child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: children)),
          ),
          if (bottom != null)
            Padding(
                padding: const EdgeInsets.fromLTRB(20, 8, 20, 16),
                child: SizedBox(width: double.infinity, child: bottom)),
        ]),
      );
}

void open(BuildContext context, Widget screen) =>
    Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => screen));
