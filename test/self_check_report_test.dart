@TestOn('vm')
library;

import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:omni_accelerant/src/boot/self_check_exit_io.dart';

void main() {
  test('a report is one JSON line the hand receipt reads back', () async {
    final Directory dir = await Directory.systemTemp.createTemp('omni-report');
    addTearDown(() => dir.delete(recursive: true));
    final String path = '${dir.path}/report.json';
    writeSelfCheckReport(path, <String, Object?>{
      'provider': 'cuda',
      'error': null,
    });
    final String text = await File(path).readAsString();
    expect(text, endsWith('}\n'));
    expect(jsonDecode(text), <String, Object?>{
      'provider': 'cuda',
      'error': null,
    });
    expect(utf8.decode(await readSelfCheckFile(path)), text);
  });
}
