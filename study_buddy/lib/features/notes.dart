import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../config/theme.dart';
import '../core/app_state.dart';
import '../core/export_notes.dart';
import '../shared/widgets.dart';

/// Lets the child pick .md or .pdf, then saves the file on the device.
Future<void> downloadNotes(BuildContext context, WidgetRef ref,
    List<SavedAnswer> notes, String title) async {
  final messenger = ScaffoldMessenger.of(context);
  final save = ref.read(saveFileProvider);
  final childName = ref.read(appProvider).name;
  final format = await showModalBottomSheet<NoteFormat>(
    context: context,
    backgroundColor: Palette.page,
    isScrollControlled: true,
    builder: (c) => SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text('Download as', style: Theme.of(c).textTheme.titleLarge),
              const SizedBox(height: 14),
              FilledButton.icon(
                  onPressed: () => Navigator.pop(c, NoteFormat.pdf),
                  icon: const Icon(Icons.picture_as_pdf_rounded),
                  label: const Text('PDF, to read or print')),
              const SizedBox(height: 10),
              OutlinedButton.icon(
                  onPressed: () => Navigator.pop(c, NoteFormat.markdown),
                  icon: const Icon(Icons.description_outlined),
                  label: const Text('Text file (.md), to edit')),
            ]),
      ),
    ),
  );
  if (format == null) return;
  String message;
  try {
    final bytes = await exportNotes(notes, format, childName: childName);
    final saved = await save(notesFileName(title, format), bytes, format.mime);
    message = saved ? 'Your file is saved.' : 'Download cancelled.';
  } catch (_) {
    message = 'The file could not be saved. Please try again.';
  }
  messenger
    ..hideCurrentSnackBar()
    ..showSnackBar(SnackBar(content: Text(message)));
}

class NotesScreen extends ConsumerWidget {
  const NotesScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final app = ref.watch(appProvider);
    final notes = app.savedAnswers;
    final text = Theme.of(context).textTheme;
    return Scaffold(
      appBar: AppBar(title: const Text('My notes')),
      body: PageBody(
        bottom: FilledButton.icon(
            onPressed: () => open(context, const WriteNoteScreen()),
            icon: const Icon(Icons.edit_rounded),
            label: const Text('Write a note')),
        children: [
          if (notes.isEmpty)
            const OwlSays('Nothing here yet. Write a note, or press "Save this '
                'answer" when an answer helps you.')
          else ...[
            OutlinedButton.icon(
                onPressed: () =>
                    downloadNotes(context, ref, [...notes], 'all notes'),
                icon: const Icon(Icons.download_rounded),
                label: const Text('Download all notes')),
            const SizedBox(height: 16),
          ],
          for (final a in notes.reversed)
            Padding(
              key: ObjectKey(a),
              padding: const EdgeInsets.only(bottom: 12),
              child: Material(
                color: Palette.card,
                borderRadius: BorderRadius.circular(20),
                clipBehavior: Clip.antiAlias,
                child: ExpansionTile(
                  shape: const Border(),
                  title: Text(a.question, style: text.titleMedium),
                  subtitle: Text('${a.subject}, ${noteDate(a.date)}'),
                  childrenPadding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
                  expandedCrossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(a.text, style: text.bodyLarge),
                    Wrap(children: [
                      TextButton.icon(
                          onPressed: () =>
                              downloadNotes(context, ref, [a], a.question),
                          icon: const Icon(Icons.download_rounded),
                          label: const Text('Download')),
                      TextButton.icon(
                          style: TextButton.styleFrom(
                              foregroundColor: Palette.coral),
                          onPressed: () => app.removeAnswer(a),
                          icon: const Icon(Icons.delete_outline_rounded),
                          label: const Text('Remove')),
                    ]),
                  ],
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class WriteNoteScreen extends ConsumerStatefulWidget {
  const WriteNoteScreen({super.key});
  @override
  ConsumerState<WriteNoteScreen> createState() => _WriteNoteScreenState();
}

class _WriteNoteScreenState extends ConsumerState<WriteNoteScreen> {
  final _title = TextEditingController(), _text = TextEditingController();

  @override
  void dispose() {
    _title.dispose();
    _text.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final style = Theme.of(context).textTheme.bodyLarge;
    return Scaffold(
      appBar: AppBar(title: const Text('Write a note')),
      body: PageBody(
        bottom: ListenableBuilder(
          listenable: Listenable.merge([_title, _text]),
          builder: (_, __) => FilledButton(
              onPressed: _title.text.trim().isEmpty || _text.text.trim().isEmpty
                  ? null
                  : () {
                      ref.read(appProvider).saveAnswer(
                          _title.text.trim(), _text.text.trim(), 'My note');
                      Navigator.of(context).pop();
                    },
              child: const Text('Save note')),
        ),
        children: [
          TextField(
              key: const Key('note-title'),
              controller: _title,
              maxLength: 80,
              style: style,
              decoration:
                  const InputDecoration(labelText: 'Title', counterText: '')),
          const SizedBox(height: 14),
          TextField(
              key: const Key('note-text'),
              controller: _text,
              minLines: 8,
              maxLines: null,
              maxLength: 5000,
              style: style,
              decoration: const InputDecoration(
                  hintText: 'Write what you learned', counterText: '')),
        ],
      ),
    );
  }
}
