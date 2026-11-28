import 'dart:typed_data';

/// Natively there is no browser file dialog on this page; the native app detects through its webcam page.
Future<Uint8List?> pickImageFile() async => null;

/// Natively nothing is dropped on this page.
void Function() listenForDroppedImages(
  void Function(Uint8List bytes) onImage,
) => () {};
