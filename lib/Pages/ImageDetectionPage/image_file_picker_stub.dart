import 'dart:io';
import 'dart:typed_data';

/// Natively there is no browser file dialog; the native page reads a typed path with [readImagePath].
Future<Uint8List?> pickImageFile() async => null;

/// Natively nothing is dropped on this page.
void Function() listenForDroppedImages(
  void Function(Uint8List bytes) onImage,
) => () {};

/// The bytes of the image file at [path]; `null` when it cannot be read.
Future<Uint8List?> readImagePath(String path) async {
  try {
    return await File(path).readAsBytes();
  } on FileSystemException {
    return null;
  }
}
