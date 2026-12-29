import 'dart:io';
import 'dart:typed_data';

/// Throws when a library in [folder], by default the program's own `lib`, was cut off, as by an unfinished unpacking.
/// Linux kills a process that loads such a file, before it can say anything; Windows refuses the file instead.
void requireWholeLibraries([Directory? folder]) {
  if (!Platform.isLinux) return;
  final Directory libraries =
      folder ??
      Directory('${File(Platform.resolvedExecutable).parent.path}/lib');
  if (!libraries.existsSync()) return;
  for (final File file in libraries.listSync().whereType<File>()) {
    if (!_isWhole(file)) throw FileSystemException('cut off', file.path);
  }
}

/// Whether [file] reaches to the end of every segment that its 64-bit ELF header has loaded; another file counts as whole.
bool _isWhole(File file) {
  final RandomAccessFile open = file.openSync();
  try {
    final ByteData header = ByteData.sublistView(open.readSync(64));
    if (header.lengthInBytes < 64 || header.getUint64(0) >> 16 != _elf64) {
      return true;
    }
    final int size = header.getUint16(54, Endian.little);
    final int count = header.getUint16(56, Endian.little);
    open.setPositionSync(header.getUint64(32, Endian.little));
    final ByteData segments = ByteData.sublistView(open.readSync(size * count));
    if (segments.lengthInBytes < size * count) return false;
    final int length = open.lengthSync();
    for (int at = 0; at < size * count; at += size) {
      final int end =
          segments.getUint64(at + 8, Endian.little) +
          segments.getUint64(at + 32, Endian.little);
      if (segments.getUint32(at, Endian.little) == _load && end > length) {
        return false;
      }
    }
    return true;
  } finally {
    open.closeSync();
  }
}

/// `\x7fELF`, 64-bit, little-endian: the first six bytes of every library this app ships for Linux.
const int _elf64 = 0x7f454c460201;

/// The type of a segment that is loaded.
const int _load = 1;
