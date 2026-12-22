import 'dart:typed_data';

import 'package:anthology/Media/Files/file_actions.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart' show NumberFormat;
import 'package:material_ui/material_ui.dart';

import 'package:omni_accelerant/Pages/AiPlaygroundPage/ai_page_frame.dart';
import 'package:omni_accelerant/Pages/AiPlaygroundPage/ai_start.dart';
import 'package:omni_accelerant/Pages/CameraSettingsPage/class_labels.dart';
import 'package:omni_accelerant/Pages/ImageDetectionPage/detection_view.dart';
import 'package:omni_accelerant/l10n/app_localizations.dart';
import 'package:omni_accelerant/src/inference/inference_backend.dart';
import 'package:omni_accelerant/src/inference/native_image_detection.dart';

/// A photo of two cats for whoever has no picture at hand.
const String detectionExampleAsset = 'assets/images/two-cats.jpg';

/// The example's bytes.
Future<Uint8List> loadDetectionExample(BuildContext context) async =>
    Uint8List.sublistView(
      await DefaultAssetBundle.of(context).load(detectionExampleAsset),
    );

/// A picture from the system's dialog, filtered to what the detectors decode; null when the dialog was cancelled.
Future<Uint8List?> pickDetectionImage(
  BuildContext context,
  FileActions? actions,
) async {
  final picked = await (actions ?? FileActionsScope.of(context)).pickFile(
    label: AppLocalizations.of(context)!.imageDetectionFileType,
    extensions: imageDetectionExtensions,
    mimeTypes: imageDetectionMimeTypes,
  );
  return picked?.bytes;
}

/// How long a detection took as people read it, `531 ms` or `12.4 s`; the first one also warms the model up.
String detectionTime(double ms, AppLocalizations l10n) => ms < 1000
    ? '${ms.round()} ms'
    : '${NumberFormat('0.0', l10n.localeName).format(ms / 1000)} s';

/// A picture with what was found in it, and that in one line.
typedef DetectedImage = ({Uint8List image, ImageDetection found, String line});

/// A picture and what is known of it: side by side where both are in view at once, one below the other on a phone.
class StagePair extends StatelessWidget {
  const StagePair({super.key, required this.picture, required this.facts});

  /// Takes its own shape within the stage's height.
  final Widget picture;

  /// The words and controls that go with it, told whether they stand beside it.
  final List<Widget> Function(bool beside) facts;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.all(16),
    child: LayoutBuilder(
      builder: (BuildContext context, BoxConstraints stage) {
        final bool beside = stage.maxWidth >= 660;
        final Widget framed = ConstrainedBox(
          constraints: BoxConstraints(
            maxHeight: aiStageHeight(context) - (beside ? 32 : 180),
          ),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(8),
            child: picture,
          ),
        );
        final Widget words = Column(
          crossAxisAlignment: beside
              ? CrossAxisAlignment.start
              : CrossAxisAlignment.center,
          spacing: 16,
          children: facts(beside),
        );
        return beside
            ? Row(
                children: <Widget>[
                  Expanded(child: Center(child: framed)),
                  const SizedBox(width: 24),
                  SizedBox(width: 276, child: words),
                ],
              )
            : Column(
                children: <Widget>[framed, const SizedBox(height: 16), words],
              );
      },
    ),
  );
}

/// The picture's place on both Images pages: how to hand one over, then the picture, its boxes and what was found.
class DetectionStage extends StatelessWidget {
  const DetectionStage({
    super.key,
    required this.hint,
    required this.pickLabel,
    required this.onPick,
    required this.onExample,
    this.pending,
    this.shown,
  });

  /// Where the picture stays and how to hand one over; shown before the first.
  final String hint;
  final String pickLabel;

  /// Null while no picture can be taken: a step runs, or nothing here can detect.
  final VoidCallback? onPick;
  final VoidCallback? onExample;

  /// The picture being looked at now; it covers the last result.
  final Uint8List? pending;
  final DetectedImage? shown;

  @override
  Widget build(BuildContext context) {
    final String language = Localizations.localeOf(context).languageCode;
    final Uint8List? looking = pending;
    final DetectedImage? result = looking == null ? shown : null;
    return Card(
      child: looking == null && result == null
          ? Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 56),
              child: AiStart(
                icon: Icons.add_photo_alternate_outlined,
                lines: <String>[hint],
                children: <Widget>[_steps(context, WrapAlignment.center)],
              ),
            )
          : StagePair(
              picture: result == null
                  ? Image.memory(
                      looking!,
                      fit: BoxFit.contain,
                      gaplessPlayback: true,
                    )
                  : DetectionView(image: result.image, result: result.found),
              facts: (bool beside) {
                final WrapAlignment along = beside
                    ? WrapAlignment.start
                    : WrapAlignment.center;
                return <Widget>[
                  if (looking != null) const LinearProgressIndicator(),
                  if (result != null) ...<Widget>[
                    Text(
                      key: const Key('detection-summary'),
                      result.line,
                      textAlign: beside ? TextAlign.start : TextAlign.center,
                      style: Theme.of(context).textTheme.titleMedium,
                    ),
                    if (result.found.detections.isNotEmpty)
                      Wrap(
                        alignment: along,
                        spacing: 8,
                        runSpacing: 8,
                        children: <Widget>[
                          for (final d in result.found.detections)
                            Chip(
                              label: Text(
                                '${classLabel(d.label, language)} ${(d.score * 100).round()} %',
                              ),
                            ),
                        ],
                      ),
                  ],
                  _steps(context, along),
                ];
              },
            ),
    );
  }

  Widget _steps(BuildContext context, WrapAlignment along) {
    final l10n = AppLocalizations.of(context)!;
    return Wrap(
      alignment: along,
      spacing: 12,
      runSpacing: 8,
      children: <Widget>[
        FilledButton.icon(
          key: const Key('detection-pick'),
          onPressed: onPick,
          icon: const Icon(Icons.image_outlined),
          label: Text(pickLabel),
        ),
        OutlinedButton(
          key: const Key('detection-example'),
          onPressed: onExample,
          child: Text(l10n.imageDetectionExample),
        ),
        // Every target with an Images page detects live on its camera page.
        TextButton.icon(
          key: const Key('detection-camera'),
          onPressed: () => context.go(streamRoute),
          icon: const Icon(Icons.videocam_outlined),
          label: Text(l10n.cameraDetectionStart),
        ),
      ],
    );
  }
}
