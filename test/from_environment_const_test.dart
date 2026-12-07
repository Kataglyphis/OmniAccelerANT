@TestOn('vm')
library;

import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

// dart2wasm has no runtime fromEnvironment: outside a constant it throws on the web only, as About me did.
final RegExp _call = RegExp(r'\b(bool|int|String)\.fromEnvironment\(');
final RegExp _constant = RegExp(r'(^|\s)const\s');

void main() {
  test('every fromEnvironment in lib/ is a constant', () {
    final List<String> runtime = <String>[
      for (final File file in Directory(
        'lib',
      ).listSync(recursive: true).whereType<File>())
        if (file.path.endsWith('.dart') && !file.path.contains('/src/rust/'))
          for (final (int i, String line) in file.readAsLinesSync().indexed)
            if (_call.hasMatch(line) &&
                !_constant.hasMatch(
                  line.substring(0, _call.firstMatch(line)!.start),
                ))
              '${file.path}:${i + 1}: $line',
    ];
    expect(runtime, isEmpty);
  });

  test('the rule sees a runtime call and passes a constant one', () {
    bool runtime(String line) =>
        _call.hasMatch(line) &&
        !_constant.hasMatch(line.substring(0, _call.firstMatch(line)!.start));
    expect(runtime("bool x = bool.fromEnvironment('A');"), isTrue);
    expect(runtime("bool x = const bool.fromEnvironment('A');"), isFalse);
    expect(runtime("const String x = String.fromEnvironment('A');"), isFalse);
  });
}
