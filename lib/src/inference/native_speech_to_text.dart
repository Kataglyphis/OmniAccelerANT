import 'package:omni_accelerant/src/rust/api/speech.dart';
import 'package:omni_accelerant/src/rust/api/text_models.dart'
    show TextModelEvent;
import 'package:omni_accelerant/src/speech/speech_clip_file.dart';
import 'package:omni_accelerant/src/speech/speech_engine.dart';

/// [SpeechEngine] in the Rust core: Whisper base on the CPU, which finds out the language by itself.
class RustSpeechEngine implements SpeechEngine {
  const RustSpeechEngine();

  @override
  bool get installed => speechModelInstalled();

  @override
  int get bytes => speechModelBytes();

  @override
  Stream<TextModelEvent> download() => speechModelDownload();

  @override
  void stopDownload() => speechModelCancel();

  @override
  Future<String> transcribe(String path) async {
    try {
      return await transcribeWav(path: path);
    } finally {
      await deleteSpeechClip(path);
    }
  }
}
