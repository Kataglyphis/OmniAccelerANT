@TestOn('vm')
library;

import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

/// The web lane runs these files in Chrome, where `dart:io` compiles and throws at its first use. No pull request runs
/// that lane, so the platform a file needs is checked here.
void main() {
  test('a test file that imports dart:io names the VM as its platform', () {
    final List<String> silent = <String>[];
    for (final FileSystemEntity entity in Directory('test').listSync()) {
      if (entity is! File || !entity.path.endsWith('_test.dart')) continue;
      final String source = entity.readAsStringSync();
      if (!source.contains("import 'dart:io'")) continue;
      if (!RegExp(r"^@TestOn\('vm'\)", multiLine: true).hasMatch(source)) {
        silent.add(entity.path);
      }
    }
    expect(silent, isEmpty, reason: "add @TestOn('vm') to $silent");
  });
}
