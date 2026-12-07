@TestOn('vm')
library;

import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

// TP-W9.4: these pages say a status through ANThology's tones, never a fixed hue or the raw error role.
const List<String> _pages = <String>[
  'lib/Pages/StreamPage',
  'lib/Pages/AiPlaygroundPage',
  'lib/Pages/ImageDetectionPage',
  'lib/src/camera_view',
];
final RegExp _ownColour = RegExp(
  r'\bColors\.(red|green|orange|amber|blueGrey|yellow)\b|colorScheme\.error\b',
);

List<File> _dart(String dir) => <File>[
  for (final File file in Directory(
    dir,
  ).listSync(recursive: true).whereType<File>())
    if (file.path.endsWith('.dart')) file,
];

void main() {
  test('the Stream, AI and Images pages colour no status of their own', () {
    final List<String> own = <String>[
      for (final String dir in _pages)
        for (final File file in _dart(dir))
          for (final (int i, String line) in file.readAsLinesSync().indexed)
            if (_ownColour.hasMatch(line)) '${file.path}:${i + 1}: $line',
    ];
    expect(own, isEmpty);
  });

  test('each of those pages uses the shared status widgets', () {
    for (final String dir in _pages.take(3)) {
      expect(
        _dart(dir).any(
          (File file) => file.readAsStringSync().contains(
            'package:anthology/Widgets/Status/status_widgets.dart',
          ),
        ),
        isTrue,
        reason: dir,
      );
    }
  });

  test('the rule sees a fixed hue and the error role', () {
    expect(_ownColour.hasMatch('color: Colors.orange,'), isTrue);
    expect(_ownColour.hasMatch('Theme.of(context).colorScheme.error'), isTrue);
    expect(_ownColour.hasMatch('scheme.errorContainer'), isFalse);
    expect(_ownColour.hasMatch('Colors.white'), isFalse);
  });
}
