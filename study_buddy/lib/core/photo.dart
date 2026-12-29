import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_mlkit_text_recognition/google_mlkit_text_recognition.dart';
import 'package:image_picker/image_picker.dart';

/// Takes a photo and gives the pieces of text in it, from top to bottom.
/// Null if the child came back without a photo.
typedef ReadPhoto = Future<List<String>?> Function();

Future<List<String>?> _readPhoto() async {
  if (kIsWeb) throw UnsupportedError('Only in the phone app');
  final photo = await ImagePicker()
      .pickImage(source: ImageSource.camera, maxWidth: 2400, maxHeight: 2400);
  if (photo == null) return null;
  final reader = TextRecognizer(script: TextRecognitionScript.latin);
  try {
    final found =
        await reader.processImage(InputImage.fromFilePath(photo.path));
    final blocks = [...found.blocks]
      ..sort((a, b) => a.boundingBox.top.compareTo(b.boundingBox.top));
    return [
      for (final b in blocks)
        if (b.text.trim().length > 2)
          b.text.replaceAll(RegExp(r'\s+'), ' ').trim(),
    ];
  } finally {
    await reader.close();
    // Photos are never kept.
    try {
      await File(photo.path).delete();
    } on FileSystemException {
      // Already gone.
    }
  }
}

final photoProvider = Provider<ReadPhoto>((ref) => _readPhoto);
