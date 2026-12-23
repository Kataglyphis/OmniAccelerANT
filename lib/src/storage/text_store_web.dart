import 'package:omni_accelerant/src/storage/storage_scope.dart';
import 'package:omni_accelerant/src/storage/text_store.dart';
import 'package:web/web.dart' as web;

/// The browser's local storage for this origin, under [key].
class LocalStorageTextStore implements TextStore {
  LocalStorageTextStore(this.key);

  final String key;

  @override
  Future<String?> read() async => web.window.localStorage.getItem(key);

  @override
  Future<void> write(String text) async =>
      web.window.localStorage.setItem(key, text);
}

TextStore appTextStore(String name) =>
    LocalStorageTextStore('omni_accelerant$storageScope.$name');
