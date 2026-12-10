import 'package:omni_accelerant/src/rust/api/speech.dart' show transcribeWav;
import 'package:omni_accelerant/src/speech/speech_clip_file.dart';

/// Transcribes the clip at [path] through the Rust core's `transcribeWav` (Whisper base on the CPU; the language is
/// detected unless [language] names one), then removes the clip, whether or not the transcription worked.
Future<String> transcribeSpeechClip(String path, {String? language}) async {
  try {
    return await transcribeWav(path: path, language: language);
  } finally {
    await deleteSpeechClip(path);
  }
}
