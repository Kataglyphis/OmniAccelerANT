import 'dart:typed_data';

import 'package:anthology/Layout/ResponsiveDesign/single_page.dart';
import 'package:anthology/Pages/Footer/footer.dart';
import 'package:anthology/app_attributes.dart';
import 'package:material_ui/material_ui.dart';

import 'package:omni_accelerant/Pages/CameraSettingsPage/class_labels.dart';
import 'package:omni_accelerant/Pages/ImageDetectionPage/detection_view.dart';
import 'package:omni_accelerant/Pages/ImageDetectionPage/image_file_picker_stub.dart'
    if (dart.library.js_interop) 'package:omni_accelerant/Pages/ImageDetectionPage/image_file_picker_web.dart';
import 'package:omni_accelerant/l10n/app_localizations.dart';
import 'package:omni_accelerant/src/inference/inference_backend.dart';
import 'package:omni_accelerant/src/inference/native_image_detection.dart';

/// Still-image detection in the desktop app: a picture file from this computer through the Rust core's `detectRgba`.
class NativeImageDetectionPage extends StatefulWidget {
  const NativeImageDetectionPage({
    super.key,
    required this.appAttributes,
    required this.footer,
    this.readImage,
    this.detect,
  });

  final AppAttributes appAttributes;
  final Footer footer;

  /// Injected by widget tests; production reads the file at the typed path.
  final Future<Uint8List?> Function(String path)? readImage;

  /// Injected by widget tests; production is [detectImageNatively].
  final Future<ImageDetection> Function(Uint8List image)? detect;

  @override
  State<NativeImageDetectionPage> createState() =>
      _NativeImageDetectionPageState();
}

class _NativeImageDetectionPageState extends State<NativeImageDetectionPage> {
  final TextEditingController _path = TextEditingController();
  Uint8List? _image;
  ImageDetection? _detection;
  String? _error;
  bool _busy = false;

  @override
  void dispose() {
    _path.dispose();
    super.dispose();
  }

  Future<void> _detect() async {
    final path = _path.text.trim();
    if (_busy || path.isEmpty) return;
    final l10n = AppLocalizations.of(context)!;
    setState(() {
      _busy = true;
      _error = null;
    });
    String? error;
    Uint8List? image;
    ImageDetection? detection;
    final bytes = await (widget.readImage ?? readImagePath)(path);
    if (bytes == null) {
      error = l10n.imageDetectionUnreadable(path);
    } else {
      try {
        detection = await (widget.detect ?? detectImageNatively)(bytes);
        image = bytes;
      } on Object catch (e) {
        error = l10n.imageDetectionFailed('$e');
      }
    }
    if (!mounted) return;
    setState(() {
      _busy = false;
      _error = error;
      // A failed detection keeps the last picture and its boxes.
      if (detection != null) {
        _image = image;
        _detection = detection;
      }
    });
  }

  List<Widget> _result(
    Uint8List image,
    ImageDetection detection,
    AppLocalizations l10n,
  ) {
    final language = Localizations.localeOf(context).languageCode;
    return <Widget>[
      DetectionView(image: image, result: detection),
      const SizedBox(height: 8),
      Text(
        key: const Key('detection-summary'),
        detection.detections.isEmpty
            ? l10n.imageDetectionNothing(imageDetectionThreshold)
            : l10n.imageDetectionNativeSummary(
                detection.detections.length,
                detection.totalMs.round(),
              ),
      ),
      for (final d in detection.detections)
        Text('${classLabel(d.label, language)} · ${(d.score * 100).round()} %'),
      const SizedBox(height: 12),
    ];
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final image = _image;
    final detection = _detection;
    final error = _error;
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
                  Text(l10n.imageDetectionNativeHint),
                  const SizedBox(height: 12),
                  TextField(
                    key: const Key('detection-path'),
                    controller: _path,
                    decoration: InputDecoration(
                      labelText: l10n.imageDetectionPathLabel,
                      border: const OutlineInputBorder(),
                    ),
                    onSubmitted: (_) => _detect(),
                  ),
                  const SizedBox(height: 12),
                  Align(
                    alignment: Alignment.centerLeft,
                    child: FilledButton.icon(
                      key: const Key('detection-pick'),
                      onPressed: _busy ? null : _detect,
                      icon: const Icon(Icons.image_search),
                      label: Text(
                        _busy
                            ? l10n.imageDetectionDetecting
                            : l10n.imageDetectionDetect,
                      ),
                    ),
                  ),
                  const SizedBox(height: 12),
                  if (error != null)
                    Text(
                      key: const Key('detection-error'),
                      error,
                      style: TextStyle(
                        color: Theme.of(context).colorScheme.error,
                      ),
                    ),
                  if (image != null && detection != null)
                    ..._result(image, detection, l10n),
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }
}
