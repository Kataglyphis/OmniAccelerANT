import 'package:record/record.dart';

import 'package:omni_accelerant/src/speech/speech_clip_file.dart';

/// The clip the dictation page records: 16 kHz, mono, 16-bit WAV, which the Rust core reads as it is.
const RecordConfig speechClipConfig = RecordConfig(
  encoder: AudioEncoder.wav,
  sampleRate: 16000,
  numChannels: 1,
);

/// Records one clip. The page asks for the permission, starts, stops, and gets the file the clip was written to.
abstract interface class SpeechClipRecorder {
  Future<bool> hasPermission();

  Future<void> start();

  /// Ends the clip and returns its file, or null when no clip was running.
  Future<String?> stop();

  Future<void> dispose();
}

/// [SpeechClipRecorder] on the `record` package; on Linux that package captures with `parecord` and encodes with `ffmpeg`.
class RecordPackageClipRecorder implements SpeechClipRecorder {
  RecordPackageClipRecorder({AudioRecorder? recorder})
    : _recorder = recorder ?? AudioRecorder();

  final AudioRecorder _recorder;

  @override
  Future<bool> hasPermission() => _recorder.hasPermission();

  @override
  Future<void> start() async {
    final String path = await newSpeechClipPath();
    await _recorder.start(speechClipConfig, path: path);
  }

  @override
  Future<String?> stop() => _recorder.stop();

  @override
  Future<void> dispose() => _recorder.dispose();
}
