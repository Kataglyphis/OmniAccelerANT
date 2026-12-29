import 'dart:typed_data';

import 'package:anthology/Media/Files/file_actions.dart';
import 'package:anthology/Widgets/Detection/detection_overlay.dart';
import 'package:intl/intl.dart' show NumberFormat;
import 'package:material_ui/material_ui.dart';

import 'package:omni_accelerant/l10n/app_localizations.dart';
import 'package:omni_accelerant/l10n/shared_words.dart';
import 'package:omni_accelerant/src/inference/inference_backend.dart';
import 'package:omni_accelerant/src/inference/native_image_detection.dart';

/// The browser's and the native still-image detector's answer as boxes to draw.
OverlayFrame overlayOf(ImageDetection detection) => OverlayFrame(
  source: Size(detection.width.toDouble(), detection.height.toDouble()),
  boxes: <OverlayBox>[
    for (final d in detection.detections)
      OverlayBox(
        rect: Rect.fromLTRB(d.x1, d.y1, d.x2, d.y2),
        classId: d.classId,
        label: d.label,
        score: d.score,
      ),
  ],
);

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
    label: AppLocalizations.of(context)!.shared.imageDetectionFileType,
    extensions: imageDetectionExtensions,
    mimeTypes: imageDetectionMimeTypes,
  );
  return picked?.bytes;
}

/// How long a detection took as people read it, `531 ms` or `12.4 s`; the first one also warms the model up.
String detectionTime(double ms, AppLocalizations l10n) => ms < 1000
    ? '${ms.round()} ms'
    : '${NumberFormat('0.0', l10n.localeName).format(ms / 1000)} s';
