import 'package:omni_accelerant/src/storage/text_store_io.dart'
    if (dart.library.js_interop) 'package:omni_accelerant/src/storage/text_store_web.dart'
    as platform;

/// One text kept between runs, such as a settings file's JSON.
abstract interface class TextStore {
  /// The saved text, or null when nothing was saved yet.
  Future<String?> read();

  Future<void> write(String text);
}

/// `<app support dir>/<name>.json` on native builds; the browser's local storage, key `omni_accelerant.<name>`, on the web.
TextStore appTextStore(String name) => platform.appTextStore(name);
