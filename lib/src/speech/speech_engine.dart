import 'package:omni_accelerant/src/rust/api/text_models.dart'
    show TextModelEvent;

/// Writes down what a clip says, with a model that is downloaded once.
abstract interface class SpeechEngine {
  /// Whether the model is on this computer.
  bool get installed;

  /// The size of the model's download.
  int get bytes;

  /// Fetches and checks the model; a stopped download ends as a failed one.
  Stream<TextModelEvent> download();

  void stopDownload();

  /// The words in the clip at [path], which is gone afterwards.
  Future<String> transcribe(String path);
}
