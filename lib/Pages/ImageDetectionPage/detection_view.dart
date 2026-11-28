import 'dart:typed_data';

import 'package:material_ui/material_ui.dart';

import 'package:omni_accelerant/src/inference/inference_backend.dart';

/// The image with its boxes and labels drawn over it, scaled to the width it gets.
class DetectionView extends StatelessWidget {
  const DetectionView({super.key, required this.image, required this.result});

  final Uint8List image;
  final ImageDetection result;

  @override
  Widget build(BuildContext context) {
    final aspect = result.width > 0 && result.height > 0
        ? result.width / result.height
        : 4 / 3;
    return AspectRatio(
      aspectRatio: aspect,
      child: Stack(
        fit: StackFit.expand,
        children: [
          Image.memory(image, fit: BoxFit.fill, gaplessPlayback: true),
          DetectionBoxes(result: result),
        ],
      ),
    );
  }
}

/// The boxes and labels of [result], scaled to whatever they are laid over: an image or the camera's video.
class DetectionBoxes extends StatelessWidget {
  const DetectionBoxes({super.key, required this.result});

  final ImageDetection result;

  @override
  Widget build(BuildContext context) => CustomPaint(
    key: const Key('detection-boxes'),
    painter: _BoxesPainter(result, Theme.of(context).colorScheme.primary),
  );
}

class _BoxesPainter extends CustomPainter {
  _BoxesPainter(this.result, this.color);

  final ImageDetection result;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    if (result.width <= 0 || result.height <= 0) return;
    final sx = size.width / result.width;
    final sy = size.height / result.height;
    final stroke = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2
      ..color = color;
    for (final d in result.detections) {
      final rect = Rect.fromLTRB(d.x1 * sx, d.y1 * sy, d.x2 * sx, d.y2 * sy);
      canvas.drawRect(rect, stroke);
      final label = TextPainter(
        text: TextSpan(
          text: ' ${d.label} ${(d.score * 100).round()} % ',
          style: TextStyle(
            color: Colors.black,
            backgroundColor: color,
            fontSize: 12,
          ),
        ),
        textDirection: TextDirection.ltr,
      )..layout();
      label.paint(
        canvas,
        Offset(rect.left, (rect.top - label.height).clamp(0, size.height)),
      );
    }
  }

  @override
  bool shouldRepaint(_BoxesPainter old) =>
      old.result != result || old.color != color;
}
