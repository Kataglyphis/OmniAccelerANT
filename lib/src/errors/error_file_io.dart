import 'dart:convert';
import 'dart:ffi' show Abi;
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:omni_accelerant/src/errors/error_file.dart';
import 'package:path_provider/path_provider.dart';

/// Such as `linux_x64, Linux 6.17.0-8-generic`; neither names the computer or the person.
String get systemName => '${Abi.current()}, ${Platform.operatingSystemVersion}';

/// `errors.log` in [directory]; once it reaches [limit] bytes it becomes `errors.old.log`, in the place of the last one.
class DiskErrorFile implements ErrorFile {
  DiskErrorFile(this.directory, {this.limit = 32 * 1024});

  final Directory directory;
  final int limit;

  /// The type and places of what is noted already.
  final Set<String> _noted = <String>{};

  late final File _file = _named('errors.log');
  late final File _older = _named('errors.old.log');

  File _named(String name) =>
      File('${directory.path}${Platform.pathSeparator}$name');

  @override
  void add(Object error, StackTrace? stack) {
    if (!_noted.add('${error.runtimeType}\n${codePlaces(stack).join('\n')}')) {
      return;
    }
    final List<int> note = utf8.encode('${errorNote(error, stack)}\n\n');
    try {
      directory.createSync(recursive: true);
      if (_file.existsSync() && _file.lengthSync() + note.length > limit) {
        _file.renameSync(_older.path);
      }
      // At once: the app may be gone a moment later.
      _file.writeAsBytesSync(note, mode: FileMode.append, flush: true);
    } on FileSystemException catch (failure) {
      debugPrint('error not noted: $failure');
    }
  }

  @override
  String read() => <String>[
    for (final File file in <File>[_older, _file])
      if (file.existsSync())
        utf8.decode(file.readAsBytesSync(), allowMalformed: true),
  ].join().trimRight();

  @override
  void delete() {
    for (final File file in <File>[_older, _file]) {
      if (file.existsSync()) file.deleteSync();
    }
    _noted.clear();
  }
}

Future<ErrorFile?> openErrorFile() async {
  try {
    return DiskErrorFile(await getApplicationSupportDirectory());
  } on Object catch (error) {
    // Without it the app runs all the same.
    debugPrint('no place for the error file: $error');
    return null;
  }
}
