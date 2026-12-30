import 'dart:async';

import 'package:flutter/services.dart' show PlatformException;
import 'package:record/record.dart';

import 'package:omni_accelerant/src/speech/speech_clip_file.dart';

/// The clip a dictation records: 16 kHz, mono, 16-bit WAV, which the Rust core reads as it is.
const RecordConfig speechClipConfig = RecordConfig(
  encoder: AudioEncoder.wav,
  sampleRate: 16000,
  numChannels: 1,
);

/// Why a clip did not start, or ended by itself.
enum SpeechClipTrouble { noMicrophone, noProgram, other }

class SpeechClipFailure implements Exception {
  const SpeechClipFailure(this.trouble, this.detail);

  /// Reads the `record` package's own words, which are all it gives.
  factory SpeechClipFailure.of(String words) =>
      SpeechClipFailure(switch (words) {
        _ when words.startsWith('Cannot run ') => SpeechClipTrouble.noProgram,
        'No input device.' => SpeechClipTrouble.noMicrophone,
        // Without a sound server it starts and exits at once.
        _ when words.startsWith('parecord exited') =>
          SpeechClipTrouble.noMicrophone,
        _ => SpeechClipTrouble.other,
      }, words);

  final SpeechClipTrouble trouble;

  /// The technical side of it.
  final String detail;

  @override
  String toString() => detail;
}

/// Records one clip after another. The caller asks for the permission, starts, stops, and gets the file of the clip.
abstract interface class SpeechClipRecorder {
  /// Tells about a running clip that ends without [stop], such as when somebody unplugs the microphone. What was heard
  /// until then is still there for [stop].
  void whenLost(void Function(SpeechClipFailure failure) lost);

  Future<bool> hasPermission();

  /// Throws a [SpeechClipFailure] when nothing can be recorded.
  Future<void> start();

  /// Ends the clip and returns its file, or null when there is none.
  Future<String?> stop();

  /// Ends the clip and removes its file.
  Future<void> cancel();

  Future<void> dispose();
}

/// [SpeechClipRecorder] on the `record` package; on Linux that package captures with `parecord` and encodes with `ffmpeg`.
class RecordPackageClipRecorder implements SpeechClipRecorder {
  RecordPackageClipRecorder({AudioRecorder? recorder})
    : _recorder = recorder ?? AudioRecorder();

  final AudioRecorder _recorder;
  final List<StreamSubscription<Object?>> _watching =
      <StreamSubscription<Object?>>[];

  /// The file of a clip that ended by itself; the package forgets it.
  String? _lostClip;

  @override
  void whenLost(void Function(SpeechClipFailure failure) lost) {
    _watching
      ..add(
        _recorder
            .onStateChanged()
            // This app never pauses a clip: the package does, when no microphone is left.
            .where((RecordState state) => state == RecordState.pause)
            .listen((_) => lost(SpeechClipFailure.of('No input device.'))),
      )
      ..add(
        _recorder
            .onStopped()
            .where((RecordStop end) => end.reason != RecordStopReason.stop)
            .listen((RecordStop end) {
              _lostClip = end.path;
              lost(SpeechClipFailure.of(end.error ?? end.reason.name));
            }),
      );
  }

  @override
  Future<bool> hasPermission() => _recorder.hasPermission();

  @override
  Future<void> start() async {
    final String path = await newSpeechClipPath();
    _lostClip = null;
    try {
      await _recorder.start(speechClipConfig, path: path);
    } on PlatformException catch (e) {
      throw SpeechClipFailure.of(e.message ?? e.code);
    }
  }

  @override
  Future<String?> stop() async => await _recorder.stop() ?? _lostClip;

  @override
  Future<void> cancel() => _recorder.cancel();

  @override
  Future<void> dispose() async {
    for (final StreamSubscription<Object?> one in _watching) {
      await one.cancel();
    }
    await _recorder.dispose();
  }
}
