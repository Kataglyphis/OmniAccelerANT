/// The browser build records no clip files: the dictation page runs on the desktop only.
Future<String> newSpeechClipPath() => Future<String>.error(
  UnsupportedError('speech to text records clips on the desktop only'),
);

/// Nothing to remove where no clip is written.
Future<void> deleteSpeechClip(String path) async {}
