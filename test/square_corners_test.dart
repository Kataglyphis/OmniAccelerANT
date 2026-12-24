@TestOn('vm')
library;

import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

void main() {
  // The kataglyphis-theme is square; a part that rounds its own corners stands out from the rest.
  test('no part of the app rounds a corner', () {
    final RegExp round = RegExp(
      r'(?:BorderRadius|Radius)\.(?:circular|elliptical)\(|ClipRRect|RRect\.from|StadiumBorder',
    );
    final List<File> sources = <File>[
      for (final FileSystemEntity file in Directory(
        'lib',
      ).listSync(recursive: true))
        if (file is File && file.path.endsWith('.dart')) file,
    ];
    expect(sources, isNotEmpty);
    expect(<String>[
      for (final File file in sources)
        if (round.hasMatch(file.readAsStringSync())) file.path,
    ], isEmpty);
  });
}
