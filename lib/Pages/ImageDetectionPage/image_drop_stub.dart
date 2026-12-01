import 'dart:typed_data';

/// Natively nothing is dropped on this page.
void Function() listenForDroppedImages(
  void Function(Uint8List bytes) onImage,
) => () {};
