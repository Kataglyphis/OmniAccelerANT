import 'dart:js_interop';
import 'dart:typed_data';

import 'package:web/web.dart' as web;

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
