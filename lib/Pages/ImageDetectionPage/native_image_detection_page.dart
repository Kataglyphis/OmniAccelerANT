import 'dart:typed_data';

import 'package:anthology/Widgets/Detection/detection_stage.dart';
import 'package:anthology/Widgets/Status/status_widgets.dart';
import 'package:anthology/Media/Files/file_actions.dart';
import 'package:anthology/Pages/Footer/footer.dart';
import 'package:anthology/Widgets/Scroll/details_tile.dart';
import 'package:anthology/app_attributes.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import 'package:omni_accelerant/Pages/AiPlaygroundPage/ai_page_frame.dart';
import 'package:omni_accelerant/Pages/ImageDetectionPage/detection_stage.dart';
import 'package:omni_accelerant/Pages/StreamPage/camera_header.dart';
import 'package:omni_accelerant/Pages/StreamPage/webcam_control.dart';
import 'package:omni_accelerant/l10n/app_localizations.dart';
import 'package:omni_accelerant/l10n/shared_words.dart';
import 'package:omni_accelerant/src/inference/apk_detector.dart';
import 'package:omni_accelerant/src/inference/execution_providers.dart';
import 'package:omni_accelerant/src/inference/inference_backend.dart';
import 'package:omni_accelerant/src/inference/native_image_detection.dart';
import 'package:omni_accelerant/src/inference/start_score.dart';

/// Still-image detection in the native apps: a picture chosen in the system's file dialog, through the Rust core's `detectRgbaOn`.
class NativeImageDetectionPage extends StatefulWidget {
  const NativeImageDetectionPage({
    super.key,
    required this.appAttributes,
    required this.footer,
    this.fileActions,
    this.detect,
  });

  final AppAttributes appAttributes;
  final Footer footer;

  /// Injected by widget tests; production takes the nearest [FileActionsScope]'s dialog.
  final FileActions? fileActions;

  /// Injected by widget tests; production is [detectImageNatively].
  final Future<ImageDetection> Function(Uint8List image)? detect;

  @override
  State<NativeImageDetectionPage> createState() =>
      _NativeImageDetectionPageState();
}

class _NativeImageDetectionPageState extends State<NativeImageDetectionPage> {
  Uint8List? _pending;
  DetectedImage? _shown;
  String? _engine;
  String _model = '';
  String? _error;
  bool _busy = false;

  /// The camera's device too: one choice for both pages.
  WebcamControl get _control => WebcamControl.instance;

  /// Detects in the picture [source] hands over; none, or a failure, keeps the last one and its boxes.
  Future<void> _detectFrom(Future<Uint8List?> Function() source) async {
    if (_busy) return;
    final l10n = AppLocalizations.of(context)!;
    setState(() {
      _busy = true;
      _error = null;
    });
    String? error;
    DetectedImage? shown = _shown;
    String? engine = _engine;
    String model = _model;
    try {
      final Uint8List? image = await source();
      if (image != null) {
        if (mounted) setState(() => _pending = image);
        final detect = widget.detect;
        final ImageDetection found = await (detect != null
            ? detect(image)
            : detectImageNatively(image, device: _control.device));
        engine = found.engine;
        model = found.model;
        shown = (
          image: image,
          found: overlayOf(found),
          line: found.detections.isEmpty
              ? l10n.shared.imageDetectionNothing(startScore())
              : l10n.imageDetectionNativeSummary(
                  found.detections.length,
                  detectionTime(found.totalMs, l10n),
                ),
        );
      }
    } on NoApkDetector {
      error = l10n.streamDetectionNoModel;
    } on Object catch (e) {
      error = l10n.shared.imageDetectionFailed('$e');
    }
    if (!mounted) return;
    setState(() {
      _busy = false;
      _pending = null;
      _error = error;
      _shown = shown;
      _engine = engine;
      _model = model;
    });
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    return AiPageFrame(
      footer: widget.footer,
      appAttributes: widget.appAttributes,
      children: <Widget>[
        CameraPageHeader(
          mode: CameraMode.photo,
          appAttributes: widget.appAttributes,
        ),
        if (_error case final String error)
          StatusNotice.error(
            error,
            key: const Key('detection-error'),
            icon: Icons.error_outline,
          ),
        DetectionStage(
          hint: l10n.imageDetectionNativeHint,
          pickLabel: _busy
              ? l10n.shared.imageDetectionDetecting
              : l10n.shared.imageDetectionPick,
          onPick: _busy
              ? null
              : () => _detectFrom(
                  () => pickDetectionImage(context, widget.fileActions),
                ),
          onExample: _busy
              ? null
              : () => _detectFrom(() => loadDetectionExample(context)),
          onCamera: () => context.go(streamRoute),
          pending: _pending,
          shown: _shown,
        ),
        if (_engine case final String engine)
          Align(
            alignment: Alignment.centerLeft,
            child: ExecutionProviderChip(
              engine: engine,
              words: _model.isEmpty
                  ? l10n.aiSourceDevice
                  : l10n.aiAgentLocal(detectorLabel(_model)),
            ),
          ),
        DetailsTile(
          key: const Key('inference-details'),
          title: l10n.shared.inferenceDetails,
          childrenPadding: const EdgeInsets.all(16),
          children: <Widget>[
            ExecutionProviderPicker(
              providers: ExecutionProviders.instance,
              offered: (p) => p.detectorDevices,
              value: _control.device,
              onChanged: (value) =>
                  setState(() => _control.remember(device: value)),
              label: l10n.detectionDevice,
              probeTooltip: l10n.epProbe,
              autoLabel: l10n.cameraDeviceAutomatic,
              enabled: !_busy,
            ),
          ],
        ),
      ],
    );
  }
}
