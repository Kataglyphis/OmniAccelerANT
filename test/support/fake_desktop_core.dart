import 'package:omni_accelerant/src/rust/api/text_models.dart';

import 'fake_detector_labels.dart';

/// A core that could run a model here, with none downloaded, and a webcam session that only ends.
class FakeDesktopCore extends FakeDetectorLabelsApi {
  @override
  void crateApiWebcamStopWebcamInference() {}

  @override
  bool crateApiTextTextLocalAvailable() => true;

  @override
  List<TextModelEntry> crateApiTextModelsTextModelCatalog() =>
      const <TextModelEntry>[];
}
