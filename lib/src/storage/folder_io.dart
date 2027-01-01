import 'dart:io';

/// Deletes the folder [path] and all in it; false, and nothing is gone, while a program holds one of its files.
bool eraseFolder(String path) {
  try {
    // First: an earlier run may have moved the folder and not deleted all of it.
    final Directory old = Directory('$path.old');
    if (old.existsSync()) old.deleteSync(recursive: true);
    if (!Directory(path).existsSync()) return true;
    // Windows renames no folder with an open file in it, so a refusal comes before the first file is gone.
    Directory(path).renameSync(old.path).deleteSync(recursive: true);
    return true;
  } on FileSystemException {
    return false;
  }
}

/// Deletes what is called like [name] in the folder [path]. Younger than an hour it stays, for another window of the app
/// may still write it.
void clearLeftovers(String path, RegExp name, {DateTime? now}) {
  final DateTime young = (now ?? DateTime.now()).subtract(
    const Duration(hours: 1),
  );
  try {
    for (final FileSystemEntity found in Directory(path).listSync()) {
      final String called = found.path.split(RegExp(r'[/\\]')).last;
      if (name.hasMatch(called) && found.statSync().modified.isBefore(young)) {
        found.deleteSync(recursive: true);
      }
    }
  } on FileSystemException {
    // No such folder yet, or a file that is in use: the next start tries again.
  }
}

/// What the files in the folder [path] take on the disk.
int folderBytes(String path) {
  try {
    return Directory(path)
        .listSync(recursive: true)
        .whereType<File>()
        .fold(0, (int sum, File file) => sum + file.lengthSync());
  } on FileSystemException {
    return 0;
  }
}
