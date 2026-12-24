import 'dart:typed_data' show Uint8List;

import 'package:flutter_rust_bridge/flutter_rust_bridge_for_generated.dart'
    show Int64List;
import 'package:omni_accelerant/Pages/CameraSettingsPage/class_labels.dart';
import 'package:omni_accelerant/src/boot/onnx_self_check.dart';
import 'package:omni_accelerant/src/inference/apk_detector.dart';
import 'package:omni_accelerant/src/inference/execution_providers.dart';
import 'package:omni_accelerant/src/inference/inference_backend.dart';
import 'package:omni_accelerant/src/rust/api/onnx.dart' show detectRgbaOn;

/// The score a box needs to be shown on the Images page, natively and in the browser.
const double imageDetectionThreshold = 0.4;

/// What Flutter's image codec decodes, as the Images pages' file dialogs filter it.
const List<String> imageDetectionExtensions = <String>[
  'jpg',
  'jpeg',
  'png',
  'gif',
  'webp',
  'bmp',
];

/// The MIME types of [imageDetectionExtensions].
const List<String> imageDetectionMimeTypes = <String>[
  'image/jpeg',
  'image/png',
  'image/gif',
  'image/webp',
  'image/bmp',
];

/// Decodes [encoded] and detects every class in it through the bridge's `detectRgbaOn` on [device] (empty keeps the default device); boxes under [threshold] are left out. An APK without a detector ends in [NoApkDetector].
Future<ImageDetection> detectImageNatively(
  Uint8List encoded, {
  double threshold = imageDetectionThreshold,
  String device = autoDevice,
}) async {
  final Stopwatch watch = Stopwatch()..start();
  final (Uint8List rgba, int width, int height) = await decodeRgba(encoded);
  final double decodeMs = watch.elapsedMicroseconds / 1000;
  await requireApkDetector();
  watch.reset();
  final run = detectRgbaOn(
    device: device,
    rgba: rgba,
    width: width,
    height: height,
    classes: Int64List(0),
  );
  final double runMs = watch.elapsedMicroseconds / 1000;
  final List<String> labels = detectorClassNames();
  return ImageDetection(
    width: width,
    height: height,
    detections: <Detection>[
      for (final box in run.boxes)
        if (box.score >= threshold)
          Detection(
            x1: box.x1,
            y1: box.y1,
            x2: box.x2,
            y2: box.y2,
            score: box.score,
            classId: box.classId.toInt(),
            label: box.classId.toInt() < labels.length
                ? labels[box.classId.toInt()]
                : '${box.classId}',
          ),
    ],
    ms: <String, double>{'decode': decodeMs, 'run': runMs},
    engine: run.model.isEmpty
        ? '${run.backend} on ${run.executionProvider}'
        : '${run.backend} on ${run.executionProvider} · ${run.model}',
  );
}
