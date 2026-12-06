import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';

import 'package:omni_accelerant/l10n/app_localizations.dart';
import 'package:omni_accelerant/src/inference/inference_backend.dart';

/// One box to draw, in its source's own pixels, with the name and score it is labelled with.
@immutable
class OverlayBox {
  const OverlayBox({
    required this.rect,
    required this.classId,
    required this.label,
    required this.score,
  });

  final Rect rect;

  /// The COCO class id; the class filter keeps or drops a box by it.
  final int classId;
  final String label;
  final double score;
}

/// The boxes of one frame or image and the size of the picture they were found in.
@immutable
class OverlayFrame {
  const OverlayFrame({required this.source, this.boxes = const <OverlayBox>[]});

  /// The browser's and the native still-image detector's answer.
  factory OverlayFrame.fromImageDetection(ImageDetection detection) =>
      OverlayFrame(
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

  /// Nothing found yet, over a picture of [source]'s size.
  const OverlayFrame.empty(this.source) : boxes = const <OverlayBox>[];

  final Size source;
  final List<OverlayBox> boxes;

  /// Only the boxes [keep] accepts, over the same picture.
  OverlayFrame where(bool Function(OverlayBox box) keep) =>
      OverlayFrame(source: source, boxes: boxes.where(keep).toList());
}

/// What a screen reader says for [frame]: `3 found: person ×2, cat`, the most frequent class first.
String detectionSummary(AppLocalizations l10n, OverlayFrame frame) {
  if (frame.boxes.isEmpty) return l10n.detectionNone;
  final counts = <String, int>{};
  for (final box in frame.boxes) {
    counts.update(box.label, (n) => n + 1, ifAbsent: () => 1);
  }
  final classes = counts.entries.toList()
    ..sort((a, b) => b.value.compareTo(a.value));
  return l10n.detectionSummary(
    frame.boxes.length,
    classes
        .map((e) => e.value == 1 ? e.key : '${e.key} ×${e.value}')
        .join(', '),
  );
}

/// The one overlay every camera and image view draws its boxes with: the native webcam, the browser's camera
/// and the still images alike. A screen reader reads [detectionSummary]; the painted boxes say nothing to it.
class DetectionOverlay extends StatelessWidget {
  const DetectionOverlay({super.key, required this.frame});

  final OverlayFrame frame;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final l10n = AppLocalizations.of(context);
    final paint = CustomPaint(
      key: const Key('detection-boxes'),
      painter: DetectionOverlayPainter(
        frame: frame,
        color: scheme.primary,
        textColor: scheme.onPrimary,
      ),
    );
    if (l10n == null) return paint;
    // Not a live region: a camera's summary changes many times a second; it is read when focused.
    return Semantics(
      container: true,
      label: detectionSummary(l10n, frame),
      child: paint,
    );
  }
}

/// [DetectionOverlay] for a frame that changes many times a second: only the overlay repaints, not the view.
class LiveDetectionOverlay extends StatelessWidget {
  const LiveDetectionOverlay({super.key, required this.frame});

  final ValueListenable<OverlayFrame> frame;

  @override
  Widget build(BuildContext context) => RepaintBoundary(
    child: ValueListenableBuilder<OverlayFrame>(
      valueListenable: frame,
      builder: (context, value, _) => DetectionOverlay(frame: value),
    ),
  );
}

/// Paints [frame]'s boxes, scaled from the source's pixels onto the widget, each labelled `name 87 %`.
class DetectionOverlayPainter extends CustomPainter {
  DetectionOverlayPainter({
    required this.frame,
    required this.color,
    required this.textColor,
  });

  final OverlayFrame frame;
  final Color color;
  final Color textColor;

  @override
  void paint(Canvas canvas, Size size) {
    final source = frame.source;
    if (frame.boxes.isEmpty || source.width <= 0 || source.height <= 0) return;
    final sx = size.width / source.width;
    final sy = size.height / source.height;
    final stroke = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2
      ..color = color;
    for (final box in frame.boxes) {
      final rect = Rect.fromLTRB(
        box.rect.left * sx,
        box.rect.top * sy,
        box.rect.right * sx,
        box.rect.bottom * sy,
      );
      canvas.drawRect(rect, stroke);
      final label = TextPainter(
        text: TextSpan(
          text: ' ${box.label} ${(box.score * 100).round()} % ',
          style: TextStyle(
            color: textColor,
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
  bool shouldRepaint(DetectionOverlayPainter old) =>
      old.frame != frame || old.color != color || old.textColor != textColor;
}
