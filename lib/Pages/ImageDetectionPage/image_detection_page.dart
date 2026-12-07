import 'dart:async';
import 'dart:typed_data';

import 'package:anthology/Layout/ResponsiveDesign/single_page.dart';
import 'package:anthology/Media/Files/file_actions.dart';
import 'package:anthology/Pages/Footer/footer.dart';
import 'package:anthology/app_attributes.dart';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import 'package:omni_accelerant/Pages/ImageDetectionPage/detection_view.dart';
import 'package:omni_accelerant/Pages/ImageDetectionPage/image_drop_stub.dart'
    if (dart.library.js_interop) 'package:omni_accelerant/Pages/ImageDetectionPage/image_drop_web.dart';
import 'package:omni_accelerant/Pages/ImageDetectionPage/provenance_panel.dart';
import 'package:omni_accelerant/app_target.dart';
import 'package:omni_accelerant/l10n/app_localizations.dart';
import 'package:omni_accelerant/Pages/ImageDetectionPage/detector_backend_picker.dart';
import 'package:omni_accelerant/src/inference/inference_backend.dart';
import 'package:omni_accelerant/src/inference/text_engine.dart';
import 'package:omni_accelerant/src/inference/inference_backend_stub.dart'
    if (dart.library.js_interop) 'package:omni_accelerant/src/inference/inference_backend_web.dart';
import 'package:omni_accelerant/src/inference/native_image_detection.dart';

/// The Images page's route: off the rail, which has no room for a seventh entry on a phone.
const String imageDetectionRoute = '/imageDetection';

/// The targets that run the Images page: ORT Web in the browser, the Rust core and its fetched model on the desktop.
const Set<AppTarget> imageDetectionTargets = <AppTarget>{
  AppTarget.web,
  AppTarget.desktop,
};

/// Whether this build runs the Images page; elsewhere it has neither a route nor a link.
bool imageDetectionAvailable() =>
    imageDetectionTargets.contains(currentAppTarget);

/// The way to the Images page from the AI page, where the hosted app opens; absent where the page cannot run.
class ImageDetectionLink extends StatelessWidget {
  const ImageDetectionLink({super.key});

  @override
  Widget build(BuildContext context) => !imageDetectionAvailable()
      ? const SizedBox.shrink()
      : Padding(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 0),
          child: Align(
            child: OutlinedButton.icon(
              key: const Key('image-detection-link'),
              onPressed: () => context.go(imageDetectionRoute),
              icon: const Icon(Icons.image_search),
              label: Text(
                kIsWeb
                    ? AppLocalizations.of(context)!.imageDetectionOpen
                    : AppLocalizations.of(context)!.imageDetectionOpenNative,
              ),
            ),
          ),
        );
}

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
  static const double threshold = imageDetectionThreshold;

  late InferenceBackend _backend;
  late final bool _ownsBackend;
  BrowserTextBackend _detector = browserDetectorBackend.value;
  late final void Function() _stopDrops;
  InferenceProbe? _probe;
  Uint8List? _image;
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
      _image = null;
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
    final picked = await (widget.fileActions ?? FileActionsScope.of(context))
        .pickFile(
          label: AppLocalizations.of(context)!.imageDetectionFileType,
          extensions: imageDetectionExtensions,
          mimeTypes: imageDetectionMimeTypes,
        );
    if (picked != null) await _detect(picked.bytes);
  }

  Future<void> _detect(Uint8List bytes) async {
    if (_busy || !mounted) return;
    setState(() => _image = bytes);
    await _run(() => _backend.detect(bytes, threshold: threshold));
  }

  /// The picked image with its boxes, the summary line and one line per box.
  List<Widget> _result(
    Uint8List image,
    ImageDetection detection,
    InferenceProbe probe,
    AppLocalizations l10n,
  ) => <Widget>[
    DetectionView(image: image, result: detection),
    const SizedBox(height: 8),
    Text(
      key: const Key('detection-summary'),
      detection.detections.isEmpty
          ? l10n.imageDetectionNothing(threshold)
          : l10n.imageDetectionSummary(
              detection.detections.length,
              detection.totalMs.round(),
              probe.provenance!.onGpu
                  ? l10n.inferenceProviderGpu
                  : l10n.inferenceProviderCpu,
            ),
    ),
    for (final d in detection.detections)
      Text('${d.label} · ${(d.score * 100).round()} %'),
    const SizedBox(height: 12),
  ];

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final probe = _probe;
    final detection = probe?.detection;
    final image = _image;
    return SinglePage(
      footer: widget.footer,
      appAttributes: widget.appAttributes,
      showMediumSizeLayout: widget.appAttributes.showMediumSizeLayout,
      showLargeSizeLayout: widget.appAttributes.showLargeSizeLayout,
      children: <Widget>[
        Padding(
          padding: const EdgeInsets.all(16),
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 820),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(
                    l10n.imageDetectionTitle,
                    style: Theme.of(context).textTheme.headlineSmall,
                  ),
                  const SizedBox(height: 8),
                  Text(l10n.imageDetectionHint),
                  const SizedBox(height: 12),
                  DetectorBackendPicker(
                    value: _detector,
                    onChanged: _busy ? null : _choose,
                  ),
                  const SizedBox(height: 12),
                  Align(
                    alignment: Alignment.centerLeft,
                    child: FilledButton.icon(
                      key: const Key('detection-pick'),
                      onPressed: _busy || probe?.provenance == null
                          ? null
                          : _pick,
                      icon: const Icon(Icons.image_outlined),
                      label: Text(
                        _busy && probe != null
                            ? l10n.imageDetectionDetecting
                            : l10n.imageDetectionPick,
                      ),
                    ),
                  ),
                  const SizedBox(height: 12),
                  if (image != null && detection != null)
                    ..._result(image, detection, probe!, l10n),
                  if (probe == null)
                    Text(l10n.inferencePlanning)
                  else
                    ProvenancePanel(probe: probe),
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }
}
