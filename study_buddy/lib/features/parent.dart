import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../config/theme.dart';
import '../core/app_state.dart';
import '../core/brain.dart';
import '../shared/widgets.dart';
import 'brain.dart';
import 'children.dart';

/// Sets a PIN the first time, and asks for it after that.
class ParentGate extends ConsumerStatefulWidget {
  const ParentGate({super.key});
  @override
  ConsumerState<ParentGate> createState() => _ParentGateState();
}

class _ParentGateState extends ConsumerState<ParentGate> {
  String _entry = '';
  String? _first;
  String? _error;

  void _tap(String digit) {
    if (_entry.length == 4) return;
    setState(() {
      _entry += digit;
      _error = null;
    });
    if (_entry.length == 4) _submit();
  }

  void _submit() {
    final app = ref.read(appProvider);
    if (!app.hasPin && _first == null) {
      setState(() {
        _first = _entry;
        _entry = '';
      });
    } else if (app.hasPin ? app.checkPin(_entry) : _entry == _first) {
      if (!app.hasPin) app.setPin(_entry);
      Navigator.of(context).pushReplacement(
          MaterialPageRoute<void>(builder: (_) => const ParentScreen()));
    } else {
      setState(() {
        _error = !app.hasPin
            ? 'The PINs did not match. Choose a PIN again.'
            : 'That PIN is not right. Try again.';
        _first = null;
        _entry = '';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final hasPin = ref.watch(appProvider).hasPin;
    return Scaffold(
      appBar: AppBar(title: const Text('Parents')),
      body: PageBody(children: [
        const SizedBox(height: 16),
        Text(
            hasPin
                ? 'Enter your PIN'
                : _first == null
                    ? 'Choose a 4-digit PIN'
                    : 'Enter the same PIN again',
            textAlign: TextAlign.center,
            style: text.headlineMedium),
        const SizedBox(height: 20),
        Semantics(
          label: '${_entry.length} of 4 digits entered',
          child: Row(mainAxisAlignment: MainAxisAlignment.center, children: [
            for (var i = 0; i < 4; i++)
              Container(
                width: 24,
                height: 24,
                margin: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: i < _entry.length ? Palette.sky : Palette.card,
                    border: Border.all(color: Palette.sky, width: 2.5)),
              ),
          ]),
        ),
        SizedBox(
          height: 56,
          child: Center(
              child: Text(_error ?? '',
                  textAlign: TextAlign.center,
                  style: text.bodyMedium!.copyWith(color: Palette.coral))),
        ),
        for (final row in const ['123', '456', '789', ' 0<'])
          Padding(
            padding: const EdgeInsets.only(bottom: 12),
            child: Row(mainAxisAlignment: MainAxisAlignment.center, children: [
              for (final k in row.split(''))
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 6),
                  child: SizedBox(
                    width: 88,
                    height: 66,
                    child: switch (k) {
                      ' ' => null,
                      '<' => IconButton(
                          tooltip: 'Delete',
                          onPressed: _entry.isEmpty
                              ? null
                              : () => setState(() => _entry =
                                  _entry.substring(0, _entry.length - 1)),
                          icon: const Icon(Icons.backspace_outlined)),
                      _ => OutlinedButton(
                          onPressed: () => _tap(k),
                          child: Text(k, style: text.titleLarge)),
                    },
                  ),
                ),
            ]),
          ),
      ]),
    );
  }
}

class ParentScreen extends ConsumerWidget {
  const ParentScreen({super.key});

  Future<void> _delete(BuildContext context, AppState app,
      {bool child = false}) async {
    final yes = await showDialog<bool>(
      context: context,
      builder: (c) => AlertDialog(
        title: Text(
            child ? 'Remove ${childLabel(app.name)}?' : 'Delete all data?'),
        content: Text(child
            ? 'This removes the stars, notes and progress of this child. It cannot be undone.'
            : 'This removes every child, all progress, notes and the PIN from this device. It cannot be undone.'),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(c, false),
              child: const Text('Keep it')),
          TextButton(
              style: TextButton.styleFrom(foregroundColor: Palette.coral),
              onPressed: () => Navigator.pop(c, true),
              child: const Text('Delete')),
        ],
      ),
    );
    if (yes == true && context.mounted) {
      Navigator.of(context).popUntil((r) => r.isFirst);
      child ? app.deleteChild(app.childId!) : app.deleteAll();
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final app = ref.watch(appProvider);
    final text = Theme.of(context).textTheme;
    final accuracy = app.quizAccuracy;
    final subjects = app.questionsBySubject.entries.toList()
      ..sort((a, b) => b.value.compareTo(a.value));
    final weak = app.weakTopics;
    Widget row(String label, String value) => Padding(
          padding: const EdgeInsets.symmetric(vertical: 8),
          child: Row(children: [
            Expanded(child: Text(label, style: text.bodyLarge)),
            Text(value, style: text.titleLarge),
          ]),
        );
    return Scaffold(
      appBar: AppBar(title: const Text('Parents')),
      body: PageBody(children: [
        Text(app.name.isEmpty ? 'Progress' : 'Progress: ${app.name}',
            style: text.headlineMedium),
        const SizedBox(height: 4),
        row('Questions asked', '${app.questionsAsked}'),
        row('Quiz answers correct',
            accuracy == null ? 'No quiz yet' : '${(accuracy * 100).round()}%'),
        row('Day streak', '${app.streak}'),
        row('Stars', '${app.stars}'),
        if (subjects.isNotEmpty) ...[
          const SizedBox(height: 18),
          Text('Questions by subject', style: text.titleLarge),
          const SizedBox(height: 8),
          for (final s in subjects)
            Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: Row(children: [
                SizedBox(width: 90, child: Text(s.key, style: text.bodyMedium)),
                Expanded(
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(8),
                    child: LinearProgressIndicator(
                        value: s.value / subjects.first.value,
                        minHeight: 20,
                        color: Palette.sky,
                        backgroundColor: Palette.card),
                  ),
                ),
                const SizedBox(width: 12),
                Text('${s.value}', style: text.titleMedium),
              ]),
            ),
        ],
        const SizedBox(height: 18),
        Text('Needs more practice', style: text.titleLarge),
        const SizedBox(height: 6),
        Text(weak.isEmpty ? 'Nothing so far.' : weak.join(', '),
            style: text.bodyLarge),
        const Divider(height: 48, color: Palette.line, thickness: 2),
        Text('Settings', style: text.headlineMedium),
        const SizedBox(height: 12),
        Text('Class', style: text.titleMedium),
        const SizedBox(height: 10),
        ClassPicker(value: app.classLevel, onChanged: app.setClass),
        const SizedBox(height: 12),
        SwitchListTile(
            contentPadding: EdgeInsets.zero,
            title: Text('Allow online voice', style: text.titleMedium),
            subtitle: Text(
                'Turn this on only if voice does not work on this phone. '
                "The child's speech is then sent to the phone's speech "
                'service, usually Google, to be turned into words.',
                style: text.bodyMedium),
            value: app.onlineVoice,
            onChanged: app.setOnlineVoice),
        if (ref.watch(brainProvider).state != BrainState.none) ...[
          const SizedBox(height: 24),
          Text('AI on this phone', style: text.titleMedium),
          const SizedBox(height: 6),
          const BrainPanel(),
        ],
        const SizedBox(height: 24),
        Text(
            app.saveError == null
                ? 'Everything is saved on this device only.'
                : 'This device could not save the data. Progress will be lost when the app closes.',
            style: text.bodyMedium!.copyWith(
                color:
                    app.saveError == null ? Palette.inkSoft : Palette.coral)),
        const SizedBox(height: 16),
        OutlinedButton.icon(
            style: OutlinedButton.styleFrom(foregroundColor: Palette.coral),
            onPressed: () => _delete(context, app, child: true),
            icon: const Icon(Icons.delete_outline_rounded),
            label: Text('Remove ${childLabel(app.name)}')),
        const SizedBox(height: 10),
        OutlinedButton.icon(
            style: OutlinedButton.styleFrom(foregroundColor: Palette.coral),
            onPressed: () => _delete(context, app),
            icon: const Icon(Icons.delete_forever_outlined),
            label: const Text('Delete all data')),
      ]),
    );
  }
}
