@TestOn('vm')
library;

import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

/// The pages show their words through the localizations, so German works everywhere: a literal `Text('…')` is a fixed
/// English word. Interpolated texts (`Text('${…}')`) carry only values and stay as they are.
void main() {
  test('no page under lib/Pages writes a Text literal', () {
    final RegExp literal = RegExp(r"Text\('[^$']");
    final List<String> found = <String>[];
    for (final FileSystemEntity entity in Directory(
      'lib/Pages',
    ).listSync(recursive: true)) {
      if (entity is! File || !entity.path.endsWith('.dart')) continue;
      final List<String> lines = entity.readAsLinesSync();
      for (var i = 0; i < lines.length; i++) {
        if (literal.hasMatch(lines[i])) {
          found.add('${entity.path}:${i + 1}: ${lines[i].trim()}');
        }
      }
    }
    expect(found, isEmpty, reason: found.join('\n'));
  });
}
