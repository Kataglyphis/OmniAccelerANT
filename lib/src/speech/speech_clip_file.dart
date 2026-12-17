// The clip files live on the desktop, where dart:io can write them; the browser build has none.
export 'speech_clip_file_stub.dart'
    if (dart.library.io) 'speech_clip_file_io.dart';
