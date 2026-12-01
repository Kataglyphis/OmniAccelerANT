import 'dart:async';
import 'dart:js_interop';
import 'dart:typed_data';

import 'package:web/web.dart' as web;

/// The browser's file dialog for one image; `null` when the visitor picks nothing.
Future<Uint8List?> pickImageFile() {
  final input = web.HTMLInputElement()
    ..type = 'file'
    ..accept = 'image/*';
  final picked = Completer<Uint8List?>();
  void done(Uint8List? bytes) {
    if (!picked.isCompleted) picked.complete(bytes);
  }

  input.onchange = ((web.Event _) {
    final file = input.files?.item(0);
    if (file == null) {
      done(null);
      return;
    }
    file.arrayBuffer().toDart.then(
      (buffer) => done(buffer.toDart.asUint8List()),
      onError: (Object _) => done(null),
    );
  }).toJS;
  // A dialog closed without a file fires cancel, not change.
  input.oncancel = ((web.Event _) => done(null)).toJS;
  input.click();
  return picked.future;
}

/// Image files dropped anywhere on the page, until the returned function is called.
void Function() listenForDroppedImages(void Function(Uint8List bytes) onImage) {
  final over = ((web.DragEvent event) => event.preventDefault()).toJS;
  final drop = ((web.DragEvent event) {
    event.preventDefault();
    final file = event.dataTransfer?.files.item(0);
    if (file == null || !file.type.startsWith('image/')) return;
    file.arrayBuffer().toDart.then(
      (buffer) => onImage(buffer.toDart.asUint8List()),
    );
  }).toJS;
  web.window.addEventListener('dragover', over);
  web.window.addEventListener('drop', drop);
  return () {
    web.window.removeEventListener('dragover', over);
    web.window.removeEventListener('drop', drop);
  };
}

/// The browser has no file paths; its page picks through [pickImageFile].
Future<Uint8List?> readImagePath(String path) async => null;
