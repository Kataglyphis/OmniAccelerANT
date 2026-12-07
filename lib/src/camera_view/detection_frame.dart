import 'package:material_ui/material_ui.dart';

/// The one frame every backend shows its picture in: the native texture, the browser's `<video>`, ObservANT's
/// WebRTC stream or a still image, at its own aspect, with the boxes laid over it.
class DetectionFrame extends StatelessWidget {
  const DetectionFrame({
    super.key,
    required this.picture,
    required this.aspectRatio,
    this.overlay,
  });

  final Widget picture;

  /// Width over height; a picture that does not know its size yet passes 4 / 3.
  final double aspectRatio;

  /// A `DetectionOverlay` or `LiveDetectionOverlay`; `null` where the source draws its boxes into the picture,
  /// as ObservANT does.
  final Widget? overlay;

  /// [width] over [height], or 4 / 3 while either is unknown.
  static double aspectOf(num width, num height) =>
      width > 0 && height > 0 ? width / height : 4 / 3;

  @override
  Widget build(BuildContext context) => AspectRatio(
    aspectRatio: aspectRatio,
    child: Stack(fit: StackFit.expand, children: <Widget>[picture, ?overlay]),
  );
}
