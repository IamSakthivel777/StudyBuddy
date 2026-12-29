import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../config/theme.dart';
import '../core/app_state.dart';
import '../shared/widgets.dart';

/// "Who is studying?" Each child has separate stars, notes and progress.
class ChildrenScreen extends ConsumerWidget {
  const ChildrenScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final app = ref.watch(appProvider);
    final text = Theme.of(context).textTheme;
    return Scaffold(
      appBar: AppBar(title: const Text('Who is studying?')),
      body: PageBody(
        bottom: OutlinedButton.icon(
            onPressed: () => open(context, const AddChildScreen()),
            icon: const Icon(Icons.add_rounded),
            label: const Text('Add another child')),
        children: [
          const OwlSays('Tap your name. Your stars and notes are only yours.'),
          for (final c in app.children)
            Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: Semantics(
                selected: c.id == app.childId,
                child: Material(
                  color:
                      c.id == app.childId ? Palette.marigoldTint : Palette.card,
                  borderRadius: BorderRadius.circular(22),
                  child: InkWell(
                    borderRadius: BorderRadius.circular(22),
                    onTap: () {
                      app.switchChild(c.id);
                      Navigator.of(context).pop();
                    },
                    child: Padding(
                      padding: const EdgeInsets.all(16),
                      child: Row(children: [
                        const Icon(Icons.face_rounded,
                            size: 44, color: Palette.sky),
                        const SizedBox(width: 14),
                        Expanded(
                          child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(childLabel(c.name),
                                    style: text.titleLarge),
                                Text(
                                    'Class ${c.classLevel}, '
                                    '${c.data['stars'] ?? 0} stars',
                                    style: text.bodyMedium),
                              ]),
                        ),
                        if (c.id == app.childId)
                          const Icon(Icons.check_circle_rounded,
                              size: 30, color: Palette.leaf),
                      ]),
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

String childLabel(String name) => name.isEmpty ? 'No name' : name;

class AddChildScreen extends ConsumerStatefulWidget {
  const AddChildScreen({super.key});
  @override
  ConsumerState<AddChildScreen> createState() => _AddChildScreenState();
}

class _AddChildScreenState extends ConsumerState<AddChildScreen> {
  final _name = TextEditingController();
  int _class = 6;

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return Scaffold(
      appBar: AppBar(title: const Text('Add a child')),
      body: PageBody(
        bottom: ValueListenableBuilder(
          valueListenable: _name,
          builder: (_, value, __) => FilledButton(
              onPressed: value.text.trim().isEmpty
                  ? null
                  : () {
                      ref.read(appProvider).addChild(value.text, _class);
                      Navigator.of(context).popUntil((r) => r.isFirst);
                    },
              child: const Text('Start studying')),
        ),
        children: [
          TextField(
              controller: _name,
              maxLength: 20,
              textCapitalization: TextCapitalization.words,
              style: text.bodyLarge,
              decoration:
                  const InputDecoration(labelText: 'Name', counterText: '')),
          const SizedBox(height: 24),
          Text('Class', style: text.titleMedium),
          const SizedBox(height: 10),
          ClassPicker(
              value: _class, onChanged: (c) => setState(() => _class = c)),
        ],
      ),
    );
  }
}
