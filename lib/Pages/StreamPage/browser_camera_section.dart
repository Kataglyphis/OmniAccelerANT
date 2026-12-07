import 'package:material_ui/material_ui.dart';

import 'package:omni_accelerant/Pages/ImageDetectionPage/camera_detection_view.dart';
import 'package:omni_accelerant/l10n/app_localizations.dart';
import 'package:omni_accelerant/src/camera/local_camera.dart';
import 'package:omni_accelerant/src/camera_view/detection_settings.dart';
import 'package:omni_accelerant/src/inference/inference_backend.dart';
import 'package:omni_accelerant/src/inference/inference_backend_stub.dart'
    if (dart.library.js_interop) 'package:omni_accelerant/src/inference/inference_backend_web.dart';

/// The browser's threshold and classes, kept while the visitor moves between pages, as the native webcam keeps its.
final DetectionSettings browserDetectionSettings = DetectionSettings(
  scoreThreshold: 0.4,
);

/// The visitor's own camera on the Stream page of the web build: detection in the browser's worker, with the same
/// frame, overlay, stats and controls as the native webcam.
class BrowserCameraSection extends StatefulWidget {
  const BrowserCameraSection({
    super.key,
    this.backend,
    this.camera,
    this.settings,
    this.video,
  });

  /// Injected by tests; production starts the browser's inference worker.
  final InferenceBackend? backend;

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
  late final InferenceBackend _backend =
      widget.backend ?? createInferenceBackend();

  @override
  void dispose() {
    if (widget.backend == null) _backend.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => ConstrainedBox(
    constraints: const BoxConstraints(maxWidth: 820),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        Text(
          AppLocalizations.of(context)!.cameraDetectionTitle,
          style: Theme.of(context).textTheme.titleMedium,
        ),
        const SizedBox(height: 8),
        CameraDetectionView(
          key: const Key('browser-camera'),
          backend: _backend,
          camera: widget.camera,
          settings: widget.settings ?? browserDetectionSettings,
          video: widget.video,
        ),
      ],
    ),
  );
}
