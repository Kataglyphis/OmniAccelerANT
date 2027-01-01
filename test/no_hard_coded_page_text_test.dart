@TestOn('vm')
library;

import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

/// The pages show their words through the localizations, so German works everywhere: a literal `Text('…')` or label is a
/// fixed English word. Interpolated texts (`Text('${…}')`) carry only values, and an address reads the same everywhere.
void main() {
  test('no page under lib/Pages writes a literal text or label', () {
    // Across lines too: the formatter breaks a long text after `Text(`.
    final RegExp literal = RegExp(
      r"(?:Text\(|\b(?!debug)(?:tooltip|label|\w+(?:Tooltip|Label|Text)):)\s*'(?!https?:)[A-Za-z]",
    );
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
