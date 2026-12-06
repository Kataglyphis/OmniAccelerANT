import 'dart:io';

import 'package:omni_accelerant/src/storage/text_store.dart';
import 'package:path_provider/path_provider.dart';

/// `<directory>/<fileName>`, the directory resolved at the first call.
class FileTextStore implements TextStore {
  FileTextStore(this.directory, this.fileName);

  final Future<Directory> Function() directory;
  final String fileName;

  Future<File> _file() async =>
      File('${(await directory()).path}${Platform.pathSeparator}$fileName');

  @override
  Future<String?> read() async {
    final file = await _file();
    return file.existsSync() ? file.readAsString() : null;
  }

  @override
  Future<void> write(String text) async {
    final file = await _file();
    await file.parent.create(recursive: true);
    // A rename replaces the file whole, so a crash mid-write leaves the previous text.
    final partial = File('${file.path}.partial');
    await partial.writeAsString(text, flush: true);
    await partial.rename(file.path);
  }
}

TextStore appTextStore(String name) =>
    FileTextStore(getApplicationSupportDirectory, '$name.json');
