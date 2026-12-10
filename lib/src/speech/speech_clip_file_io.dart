import 'dart:io';

import 'package:path_provider/path_provider.dart';

/// A new clip file in the temporary directory, named by the time the clip starts, so no clip overwrites another.
Future<String> newSpeechClipPath() async {
  final Directory dir = await getTemporaryDirectory();
  return '${dir.path}/speech-${DateTime.now().microsecondsSinceEpoch}.wav';
}

/// Removes a clip once its transcript is known: it holds speech and need not outlive the answer. A clip already gone is no error.
Future<void> deleteSpeechClip(String path) async {
  try {
    await File(path).delete();
  } on FileSystemException {
    // Already removed, or never written.
  }
}
