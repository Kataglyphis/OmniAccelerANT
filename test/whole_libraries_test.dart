// A library that was cut off is found before Linux loads it, which would kill the process.
@TestOn('vm')
library;

import 'dart:io';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:omni_accelerant/src/boot/whole_libraries_io.dart';

/// A 64-bit ELF file with a note and one loaded segment that ends at byte 400, [length] bytes of it.
Uint8List _library(int length) {
  final ByteData bytes = ByteData(400)
    ..setUint32(0, 0x7f454c46)
    ..setUint8(4, 2)
    ..setUint8(5, 1)
    ..setUint64(32, 64, Endian.little)
    ..setUint16(54, 56, Endian.little)
    ..setUint16(56, 2, Endian.little)
    // Not loaded, so its end beyond the file is no fault.
    ..setUint32(64, 4, Endian.little)
    ..setUint64(64 + 8, 5000, Endian.little)
    ..setUint32(120, 1, Endian.little)
    ..setUint64(120 + 8, 300, Endian.little)
    ..setUint64(120 + 32, 100, Endian.little);
  return Uint8List.sublistView(bytes, 0, length);
}

void main() {
  late Directory folder;

  setUp(() => folder = Directory.systemTemp.createTempSync('omni-lib-'));
  tearDown(() => folder.deleteSync(recursive: true));

  void put(String name, List<int> bytes) =>
      File('${folder.path}/$name').writeAsBytesSync(bytes);

  test('whole libraries pass, beside files that are none', () {
    put('libwhole.so', _library(400));
    put('model.onnx', <int>[1, 2, 3]);
    put('notes.txt', List<int>.filled(200, 32));
    requireWholeLibraries(folder);
    requireWholeLibraries(Directory('${folder.path}/missing'));
  });

  for (final int length in <int>[399, 150, 64]) {
    test('a library cut off at byte $length is named', () {
      put('libwhole.so', _library(400));
      put('libcut.so', _library(length));
      expect(
        () => requireWholeLibraries(folder),
        throwsA(
          isA<FileSystemException>().having(
            (FileSystemException e) => e.path,
            'path',
            endsWith('/libcut.so'),
          ),
        ),
      );
    }, skip: Platform.isLinux ? false : 'only Linux loads such a library');
  }
}
