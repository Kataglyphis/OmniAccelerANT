import 'package:anthology/Widgets/Scroll/details_tile.dart';
import 'package:material_ui/material_ui.dart';

import 'package:omni_accelerant/Pages/ImageDetectionPage/camera_detection_view.dart';
import 'package:omni_accelerant/Pages/ImageDetectionPage/detector_backend_picker.dart';
import 'package:omni_accelerant/l10n/app_localizations.dart';
import 'package:omni_accelerant/l10n/shared_words.dart';
import 'package:omni_accelerant/src/camera/local_camera.dart';
import 'package:omni_accelerant/src/camera_view/detection_settings.dart';
import 'package:omni_accelerant/src/inference/inference_backend.dart';
import 'package:omni_accelerant/src/inference/text_engine.dart';
import 'package:omni_accelerant/src/inference/inference_backend_stub.dart'
    if (dart.library.js_interop) 'package:omni_accelerant/src/inference/inference_backend_web.dart';

/// The browser's threshold and classes, kept while the visitor moves between pages, as the native webcam keeps its.
final DetectionSettings browserDetectionSettings = DetectionSettings();

/// The visitor's own camera on the live page of the web build: detection in the browser's worker, with the same
/// frame, overlay, stats and controls as the native webcam.
class BrowserCameraSection extends StatefulWidget {
  const BrowserCameraSection({
    super.key,
    this.titled = true,
    this.backend,
    this.createBackend,
    this.camera,
    this.settings,
    this.video,
  });

  /// False where the section is all the page shows, so that the page's heading already says it.
  final bool titled;

  /// Injected by tests; production starts the browser's inference worker.
  final InferenceBackend? backend;

  /// Injected by tests; production starts a worker per detector choice.
  final DetectorBackendFactory? createBackend;

  /// Injected by tests; production opens the browser's camera.
  final LocalCamera? camera;

  /// Injected by tests; production keeps [browserDetectionSettings].
  final DetectionSettings? settings;

  /// Injected by widget tests, which have no platform view.
  final Widget? video;

  @override
  State<BrowserCameraSection> createState() => _BrowserCameraSectionState();
}

class _BrowserCameraSectionState extends State<BrowserCameraSection> {
  BrowserTextBackend _detector = browserDetectorBackend.value;
  late InferenceBackend _backend = widget.backend ?? _make(_detector);

  InferenceBackend _make(BrowserTextBackend detector) =>
      (widget.createBackend ?? _platformBackend)(detector);

  static InferenceBackend _platformBackend(BrowserTextBackend detector) =>
      createInferenceBackend(detector: detector);

  /// Another detector choice: the camera view restarts on a fresh worker.
  void _choose(BrowserTextBackend detector) {
    browserDetectorBackend.value = detector;
    setState(() {
      _detector = detector;
      if (widget.backend == null) {
        _backend.dispose();
        _backend = _make(detector);
      }
    });
  }

  @override
  void dispose() {
    if (widget.backend == null) _backend.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    return ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: 820),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: 12,
        children: <Widget>[
          if (widget.titled)
            Text(
              l10n.cameraDetectionTitle,
              style: Theme.of(context).textTheme.titleMedium,
            ),
          CameraDetectionView(
            key: ValueKey(('browser-camera', _detector)),
            backend: _backend,
            camera: widget.camera,
            settings: widget.settings ?? browserDetectionSettings,
            video: widget.video,
          ),
          DetailsTile(
            title: l10n.shared.inferenceDetails,
            childrenPadding: const EdgeInsets.all(16),
            children: <Widget>[
              DetectorBackendPicker(value: _detector, onChanged: _choose),
            ],
          ),
        ],
      ),
    );
  }
}
