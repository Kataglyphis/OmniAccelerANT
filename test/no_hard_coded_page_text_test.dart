@TestOn('vm')
library;

import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

/// The pages show their words through the localizations, so German works everywhere: a literal `Text('…')` is a fixed
/// English word. Interpolated texts (`Text('${…}')`) carry only values and stay as they are.
void main() {
  test('no page under lib/Pages writes a Text literal', () {
    // Across lines too: the formatter breaks a long text after `Text(`.
    final RegExp literal = RegExp(r"Text\(\s*'[^$']");
    final List<String> found = <String>[];
    for (final FileSystemEntity entity in Directory(
      'lib/Pages',
    ).listSync(recursive: true)) {
      if (entity is! File || !entity.path.endsWith('.dart')) continue;
      final String source = entity.readAsStringSync();
      for (final RegExpMatch match in literal.allMatches(source)) {
        final int line = '\n'
            .allMatches(source.substring(0, match.start))
            .length;
        found.add('${entity.path}:${line + 1}: ${match[0]}');
      }
    }
    expect(found, isEmpty, reason: found.join('\n'));
  });
}
