@TestOn('vm')
library;

import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

Map<String, dynamic> _catalogue(String language) =>
    jsonDecode(File('lib/l10n/app_$language.arb').readAsStringSync())
        as Map<String, dynamic>;

Set<String> _keys(Map<String, dynamic> texts) => <String>{
  for (final String key in texts.keys)
    if (!key.startsWith('@')) key,
};

Set<String> _placeholders(Object? text) => <String>{
  for (final RegExpMatch hole in RegExp(r'\{(\w+)[,}]').allMatches('$text'))
    hole.group(1)!,
};

void main() {
  final Map<String, dynamic> english = _catalogue('en');
  final List<dynamic> offered =
      (jsonDecode(File('assets/settings/app_settings.json').readAsStringSync())
              as Map<String, dynamic>)['supportedLocales']
          as List<dynamic>;

  test('the app offers German, English and French', () {
    expect(offered, <String>['de', 'en', 'fr']);
  });

  for (final String language in <String>['de', 'fr']) {
    test('$language has every text, with the same placeholders', () {
      final Map<String, dynamic> texts = _catalogue(language);
      expect(_keys(texts), _keys(english));
      for (final String key in _keys(english)) {
        expect(
          _placeholders(texts[key]),
          _placeholders(english[key]),
          reason: key,
        );
      }
    });
  }
}
