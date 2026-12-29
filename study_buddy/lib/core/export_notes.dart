import 'dart:convert';
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:file_picker/file_picker.dart';
import 'package:flutter/painting.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;

import '../config/theme.dart';
import 'app_state.dart';

enum NoteFormat {
  markdown('md', 'text/markdown'),
  pdf('pdf', 'application/pdf');

  const NoteFormat(this.extension, this.mime);
  final String extension, mime;
}

/// Asks where to save, then writes the file. False if the user cancels.
/// Tests replace this.
typedef SaveFile = Future<bool> Function(
    String name, Uint8List bytes, String mime);

final saveFileProvider = Provider<SaveFile>((_) => (name, bytes, mime) async =>
    await FilePicker.saveFile(fileName: name, bytes: bytes, mimeType: mime) !=
    null);

String noteDate(DateTime d) => '${d.day.toString().padLeft(2, '0')}-'
    '${d.month.toString().padLeft(2, '0')}-${d.year}';

String notesFileName(String title, NoteFormat f) {
  final slug = title
      .toLowerCase()
      .replaceAll(RegExp('[^a-z0-9]+'), '-')
      .replaceAll(RegExp(r'^-+|-+$'), '');
  final short = slug.length > 40 ? slug.substring(0, 40) : slug;
  return 'study-buddy-${short.isEmpty ? 'notes' : short}.${f.extension}';
}

String notesToMarkdown(List<SavedAnswer> notes, {String childName = ''}) {
  // Headings are one line; body text keeps its own line breaks.
  String line(String s) => s.replaceAll(RegExp(r'\s+'), ' ').trim();
  final out = StringBuffer('# Study Buddy notes\n');
  if (childName.isNotEmpty) out.write('\nName: ${line(childName)}\n');
  for (final n in notes) {
    out.write('\n## ${line(n.question)}\n\n'
        '*${line(n.subject)}, ${noteDate(n.date)}*\n\n${n.text.trim()}\n');
  }
  return out.toString();
}

Future<Uint8List> exportNotes(List<SavedAnswer> notes, NoteFormat format,
        {String childName = ''}) async =>
    switch (format) {
      NoteFormat.markdown =>
        utf8.encode(notesToMarkdown(notes, childName: childName)),
      NoteFormat.pdf => await _pdf(notes, childName),
    };

/// Pages are drawn by Flutter and stored as pictures, because the PDF library
/// cannot join Tamil letters correctly. The words cannot be selected.
Future<Uint8List> _pdf(List<SavedAnswer> notes, String childName) async {
  const width = 1240.0, height = 1754.0, margin = 110.0; // A4 at 150 dpi
  TextStyle style(double size, FontWeight w, [Color c = Palette.ink]) =>
      TextStyle(
          fontFamily: 'BalooThambi2',
          fontSize: size,
          fontWeight: w,
          height: 1.4,
          color: c);

  final lines = <(TextPainter, ui.LineMetrics, double, double)>[];
  void add(String text, TextStyle s, {double before = 0}) {
    final p = TextPainter(
        text: TextSpan(text: text, style: s), textDirection: TextDirection.ltr)
      ..layout(maxWidth: width - margin * 2);
    var top = 0.0;
    for (final (i, m) in p.computeLineMetrics().indexed) {
      lines.add((p, m, top, i == 0 ? before : 0));
      top += m.height;
    }
  }

  add('Study Buddy notes', style(54, FontWeight.w800, Palette.sky));
  if (childName.isNotEmpty) add(childName, style(32, FontWeight.w500));
  for (final n in notes) {
    add(n.question, style(40, FontWeight.w700), before: 44);
    add('${n.subject}, ${noteDate(n.date)}',
        style(26, FontWeight.w500, Palette.inkSoft));
    add(n.text.trim(), style(31, FontWeight.w500), before: 12);
  }

  final doc = pw.Document(title: 'Study Buddy notes', creator: 'Study Buddy');
  var i = 0;
  while (i < lines.length) {
    final recorder = ui.PictureRecorder();
    final canvas = ui.Canvas(recorder)
      ..drawColor(const Color(0xFFFFFFFF), BlendMode.src);
    var y = margin;
    final first = i;
    while (i < lines.length) {
      final (painter, m, top, before) = lines[i];
      final gap = i == first ? 0.0 : before;
      if (i > first && y + gap + m.height > height - margin) break;
      y += gap;
      canvas
        ..save()
        ..clipRect(Rect.fromLTWH(0, y, width, m.height));
      painter.paint(canvas, Offset(margin, y - top));
      canvas.restore();
      y += m.height;
      i++;
    }
    final picture = recorder.endRecording();
    final image = await picture.toImage(width.toInt(), height.toInt());
    final png = await image.toByteData(format: ui.ImageByteFormat.png);
    image.dispose();
    picture.dispose();
    final page = pw.MemoryImage(png!.buffer.asUint8List());
    doc.addPage(pw.Page(
        pageFormat: PdfPageFormat.a4,
        margin: pw.EdgeInsets.zero,
        build: (_) => pw.Image(page, fit: pw.BoxFit.fill)));
  }
  return doc.save();
}
