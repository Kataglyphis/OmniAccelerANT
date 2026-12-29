import 'dart:async';
import 'dart:typed_data';

import 'package:anthology/Widgets/Detection/detection_stage.dart';
import 'package:anthology/Media/Files/file_actions.dart';
import 'package:anthology/Pages/Footer/footer.dart';
import 'package:anthology/Widgets/Scroll/details_tile.dart';
import 'package:anthology/app_attributes.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import 'package:omni_accelerant/Pages/AiPlaygroundPage/ai_page_frame.dart';
import 'package:omni_accelerant/Pages/ImageDetectionPage/detection_stage.dart';
import 'package:omni_accelerant/Pages/ImageDetectionPage/detector_backend_picker.dart';
import 'package:omni_accelerant/Pages/ImageDetectionPage/image_drop_stub.dart'
    if (dart.library.js_interop) 'package:omni_accelerant/Pages/ImageDetectionPage/image_drop_web.dart';
import 'package:omni_accelerant/Pages/ImageDetectionPage/provenance_panel.dart';
import 'package:omni_accelerant/Pages/StreamPage/camera_header.dart';
import 'package:omni_accelerant/l10n/app_localizations.dart';
import 'package:omni_accelerant/l10n/shared_words.dart';
import 'package:omni_accelerant/src/inference/inference_backend.dart';
import 'package:omni_accelerant/src/inference/inference_backend_stub.dart'
    if (dart.library.js_interop) 'package:omni_accelerant/src/inference/inference_backend_web.dart';
import 'package:omni_accelerant/src/inference/start_score.dart';
import 'package:omni_accelerant/src/inference/text_engine.dart';

export 'package:omni_accelerant/Pages/StreamPage/camera_header.dart'
    show imageDetectionRoute;

/// Still-image detection in the browser: pick or drop an image, see its boxes, the ms and which ORT Web build ran.
class ImageDetectionPage extends StatefulWidget {
  const ImageDetectionPage({
    super.key,
    required this.appAttributes,
    required this.footer,
    this.backend,
    this.createBackend,
    this.fileActions,
    this.listenForDrops,
  });

  final AppAttributes appAttributes;
  final Footer footer;

  /// Injected by widget tests; production makes the platform's own.
  final InferenceBackend? backend;

  /// Injected by widget tests; production starts a worker per detector choice.
  final DetectorBackendFactory? createBackend;

  /// Injected by widget tests; production takes the nearest [FileActionsScope]'s dialog.
  final FileActions? fileActions;

  /// Injected by widget tests; production listens for files dropped on the page.
  final void Function() Function(void Function(Uint8List bytes))?
  listenForDrops;

  @override
  State<ImageDetectionPage> createState() => _ImageDetectionPageState();
}

class _ImageDetectionPageState extends State<ImageDetectionPage> {
  late InferenceBackend _backend;
  late final bool _ownsBackend;
  BrowserTextBackend _detector = browserDetectorBackend.value;
  late final void Function() _stopDrops;
  InferenceProbe? _probe;
  Uint8List? _pending;
  DetectedImage? _shown;
  bool _busy = true;

  @override
  void initState() {
    super.initState();
    _ownsBackend = widget.backend == null;
    _backend = widget.backend ?? _make(_detector);
    _stopDrops = (widget.listenForDrops ?? listenForDroppedImages)(_detect);
    // The plan fetches only the manifest, so the panel says what this browser gets before any download.
    _run(_backend.plan);
  }

  @override
  void dispose() {
    _stopDrops();
    if (_ownsBackend) _backend.dispose();
    super.dispose();
  }

  InferenceBackend _make(BrowserTextBackend detector) =>
      (widget.createBackend ?? _platformBackend)(detector);

  static InferenceBackend _platformBackend(BrowserTextBackend detector) =>
      createInferenceBackend(detector: detector);

  /// Another detector choice: a fresh worker plans it, and the old one goes with its result.
  Future<void> _choose(BrowserTextBackend detector) async {
    browserDetectorBackend.value = detector;
    setState(() {
      _detector = detector;
      _probe = null;
      _shown = null;
    });
    if (_ownsBackend) {
      _backend.dispose();
      _backend = _make(detector);
    }
    await _run(_backend.plan);
  }

  Future<void> _run(Future<InferenceProbe> Function() step) async {
    setState(() => _busy = true);
    final probe = await step();
    if (!mounted) return;
    setState(() {
      // A refused detection keeps the last provenance, so the panel still says which build was chosen.
      _probe = probe.provenance == null && _probe?.provenance != null
          ? InferenceProbe(
              provenance: _probe!.provenance,
              errorCode: probe.errorCode,
              errorMessage: probe.errorMessage,
            )
          : probe;
      _busy = false;
    });
  }

  Future<void> _pick() async {
    final Uint8List? picked = await pickDetectionImage(
      context,
      widget.fileActions,
    );
    if (picked != null) await _detect(picked);
  }

  Future<void> _example() async => _detect(await loadDetectionExample(context));

  Future<void> _detect(Uint8List bytes) async {
    if (_busy || !mounted) return;
    setState(() => _pending = bytes);
    await _run(() => _backend.detect(bytes, threshold: startScore()));
    if (!mounted) return;
    final ImageDetection? found = _probe?.detection;
    setState(() {
      _pending = null;
      // A refused detection keeps the last picture and its boxes.
      if (found != null) {
        _shown = (image: bytes, found: overlayOf(found), line: _line(found));
      }
    });
  }

  String _line(ImageDetection found) {
    final l10n = AppLocalizations.of(context)!;
    return found.detections.isEmpty
        ? l10n.shared.imageDetectionNothing(startScore())
        : l10n.imageDetectionSummary(
            found.detections.length,
            detectionTime(found.totalMs, l10n),
            _probe!.provenance!.onGpu
                ? l10n.inferenceProviderGpu
                : l10n.inferenceProviderCpu,
          );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final InferenceProbe? probe = _probe;
    final bool ready = !_busy && probe?.provenance != null;
    return AiPageFrame(
      footer: widget.footer,
      appAttributes: widget.appAttributes,
      children: <Widget>[
        CameraPageHeader(
          mode: CameraMode.photo,
          appAttributes: widget.appAttributes,
        ),
        if (probe != null && !probe.ok)
          inferenceRefusal(
            l10n,
            probe,
            l10n.inferenceUnavailable,
            key: const Key('inference-refusal'),
          ),
        DetectionStage(
          hint: l10n.imageDetectionHint,
          pickLabel: probe == null
              ? l10n.inferencePlanning
              : _busy
              ? l10n.shared.imageDetectionDetecting
              : l10n.shared.imageDetectionPick,
          onPick: ready ? _pick : null,
          onExample: ready ? _example : null,
          onCamera: () => context.go(streamRoute),
          pending: _pending,
          shown: _shown,
        ),
        DetailsTile(
          key: const Key('inference-details'),
          title: l10n.shared.inferenceDetails,
          childrenPadding: const EdgeInsets.all(16),
          children: <Widget>[
            DetectorBackendPicker(
              value: _detector,
              onChanged: _busy ? null : _choose,
            ),
            const SizedBox(height: 16),
            if (probe?.provenance case final InferenceProvenance provenance)
              ProvenancePanel(provenance: provenance),
          ],
        ),
      ],
    );
  }
}
