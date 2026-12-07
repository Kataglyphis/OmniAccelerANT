import 'dart:typed_data';

import 'package:material_ui/material_ui.dart';

import 'package:omni_accelerant/src/camera_view/detection_frame.dart';
import 'package:omni_accelerant/src/camera_view/detection_overlay.dart';
import 'package:omni_accelerant/src/inference/inference_backend.dart';

/// The image with its boxes and labels drawn over it, in the same frame and overlay as the cameras.
class DetectionView extends StatelessWidget {
  const DetectionView({super.key, required this.image, required this.result});

  final Uint8List image;
  final ImageDetection result;

  @override
  Widget build(BuildContext context) => DetectionFrame(
    aspectRatio: DetectionFrame.aspectOf(result.width, result.height),
    picture: Image.memory(image, fit: BoxFit.fill, gaplessPlayback: true),
    overlay: DetectionOverlay(frame: OverlayFrame.fromImageDetection(result)),
  );
}
