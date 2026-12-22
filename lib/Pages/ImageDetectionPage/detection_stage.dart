import 'dart:typed_data';

import 'package:anthology/Media/Files/file_actions.dart';
import 'package:intl/intl.dart' show NumberFormat;
import 'package:material_ui/material_ui.dart';

import 'package:omni_accelerant/Pages/AiPlaygroundPage/ai_page_frame.dart';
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
    final l10n = AppLocalizations.of(context)!;
    final ThemeData theme = Theme.of(context);
    final String language = Localizations.localeOf(context).languageCode;
    final Uint8List? looking = pending;
    final DetectedImage? result = looking == null ? shown : null;
    final bool empty = looking == null && result == null;
    return Card(
      child: LayoutBuilder(
        builder: (BuildContext context, BoxConstraints card) {
          // What was found stands beside its picture, so both are in view at once; a phone has it underneath.
          final bool beside = !empty && card.maxWidth >= 700;
          final double height = aiStageHeight(context) - (beside ? 32 : 180);
          final Widget steps = Wrap(
            alignment: beside ? WrapAlignment.start : WrapAlignment.center,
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
            ],
          );
          if (empty) {
            return Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 56),
              child: Column(
                spacing: 16,
                children: <Widget>[
                  Icon(
                    Icons.add_photo_alternate_outlined,
                    size: 56,
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                  Text(hint, textAlign: TextAlign.center),
                  steps,
                ],
              ),
            );
          }
          final Widget picture = ClipRRect(
            borderRadius: BorderRadius.circular(8),
            child: ConstrainedBox(
              constraints: BoxConstraints(maxHeight: height),
              child: result == null
                  ? Image.memory(
                      looking!,
                      fit: BoxFit.contain,
                      gaplessPlayback: true,
                    )
                  : DetectionView(image: result.image, result: result.found),
            ),
          );
          final Widget facts = Column(
            crossAxisAlignment: beside
                ? CrossAxisAlignment.start
                : CrossAxisAlignment.center,
            spacing: 16,
            children: <Widget>[
              if (looking != null) const LinearProgressIndicator(),
              if (result != null) ...<Widget>[
                Text(
                  key: const Key('detection-summary'),
                  result.line,
                  textAlign: beside ? TextAlign.start : TextAlign.center,
                  style: theme.textTheme.titleMedium,
                ),
                if (result.found.detections.isNotEmpty)
                  Wrap(
                    alignment: beside
                        ? WrapAlignment.start
                        : WrapAlignment.center,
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
              steps,
            ],
          );
          return Padding(
            padding: const EdgeInsets.all(16),
            child: beside
                ? Row(
                    children: <Widget>[
                      Expanded(child: Center(child: picture)),
                      const SizedBox(width: 24),
                      SizedBox(width: 260, child: facts),
                    ],
                  )
                : Column(
                    children: <Widget>[
                      picture,
                      const SizedBox(height: 16),
                      facts,
                    ],
                  ),
          );
        },
      ),
    );
  }
}
