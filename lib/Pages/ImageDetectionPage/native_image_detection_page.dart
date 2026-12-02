import 'dart:typed_data';

import 'package:anthology/Layout/ResponsiveDesign/single_page.dart';
import 'package:anthology/Media/Files/file_actions.dart';
import 'package:anthology/Pages/Footer/footer.dart';
import 'package:anthology/app_attributes.dart';
import 'package:material_ui/material_ui.dart';

import 'package:omni_accelerant/Pages/CameraSettingsPage/class_labels.dart';
import 'package:omni_accelerant/Pages/ImageDetectionPage/detection_view.dart';
import 'package:omni_accelerant/l10n/app_localizations.dart';
import 'package:omni_accelerant/src/inference/execution_providers.dart';
import 'package:omni_accelerant/src/inference/inference_backend.dart';
import 'package:omni_accelerant/src/inference/native_image_detection.dart';

/// Still-image detection in the desktop app: a picture chosen in the system's file dialog, through the Rust core's `detectRgbaOn`.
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
  Uint8List? _image;
  ImageDetection? _detection;
  String? _error;
  bool _busy = false;
  // The picker's device; empty keeps the default device.
  String _device = '';

  Future<void> _pickAndDetect() async {
    if (_busy) return;
    final l10n = AppLocalizations.of(context)!;
    final actions = widget.fileActions ?? FileActionsScope.of(context);
    setState(() {
      _busy = true;
      _error = null;
    });
    String? error;
    Uint8List? image;
    ImageDetection? detection;
    try {
      final picked = await actions.pickFile(
        label: l10n.imageDetectionFileType,
        extensions: imageDetectionExtensions,
        mimeTypes: imageDetectionMimeTypes,
      );
      if (picked != null) {
        final detect = widget.detect;
        detection = await (detect != null
            ? detect(picked.bytes)
            : detectImageNatively(picked.bytes, device: _device));
        image = picked.bytes;
      }
    } on Object catch (e) {
      error = l10n.imageDetectionFailed('$e');
    }
    if (!mounted) return;
    setState(() {
      _busy = false;
      _error = error;
      // A failed detection or a cancelled dialog keeps the last picture and its boxes.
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
                  Align(
                    alignment: Alignment.centerLeft,
                    child: FilledButton.icon(
                      key: const Key('detection-pick'),
                      onPressed: _busy ? null : _pickAndDetect,
                      icon: const Icon(Icons.image_outlined),
                      label: Text(
                        _busy
                            ? l10n.imageDetectionDetecting
                            : l10n.imageDetectionPick,
                      ),
                    ),
                  ),
                  Align(
                    alignment: Alignment.centerLeft,
                    child: ExecutionProviderPicker(
                      providers: ExecutionProviders.instance,
                      offered: (p) => p.detectorDevices,
                      value: _device,
                      onChanged: (value) => setState(() => _device = value),
                      label: l10n.deviceNav,
                      probeTooltip: l10n.epProbe,
                      enabled: !_busy,
                    ),
                  ),
                  if (detection?.engine case final engine?)
                    Align(
                      alignment: Alignment.centerLeft,
                      child: ExecutionProviderChip(engine: engine),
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
