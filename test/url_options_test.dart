import 'dart:ui' show Locale;

import 'package:flutter_test/flutter_test.dart';
import 'package:omni_accelerant/app_pages.dart';
import 'package:omni_accelerant/src/boot/url_options.dart';
import 'package:omni_accelerant/app_target.dart';

void main() {
  test('?lang= names the starting language, any case', () {
    expect(
      localeFromUrl(
        Uri.parse('https://example.org/app/?lang=en#/aiPlayground'),
      ),
      const Locale('en'),
    );
    expect(
      localeFromUrl(Uri.parse('https://example.org/app/?lang=DE')),
      const Locale('de'),
    );
  });

  test(
    'no, an empty or a malformed lang leaves the app its first language',
    () {
      for (final String url in <String>[
        'https://example.org/app/',
        'https://example.org/app/?lang=',
        'https://example.org/app/?lang=en-US',
        'https://example.org/app/?lang=e',
        'file:///home/user/',
      ]) {
        expect(localeFromUrl(Uri.parse(url)), isNull, reason: url);
      }
    },
  );

  test(
    '?lang= comes before the saved language, and nothing leaves it to the OS',
    () {
      final Uri plain = Uri.parse('https://example.org/app/');
      final Uri english = Uri.parse('https://example.org/app/?lang=en');
      expect(startLocale(english, 'de'), const Locale('en'));
      expect(startLocale(plain, 'de'), const Locale('de'));
      expect(startLocale(plain, null), isNull);
      expect(startLocale(plain, ''), isNull);
    },
  );

  test(
    'a start route picks its rail page, anything else keeps the fallback',
    () {
      final int playground = appPages.indexWhere(
        (page) => page.route == '/aiPlayground',
      );
      expect(playground, greaterThan(0));
      expect(startPageIndex('/aiPlayground', 0, appPages), playground);
      expect(startPageIndex('', 0, appPages), 0);
      expect(startPageIndex('/noSuchPage', 2, appPages), 2);
      // A page the target does not run is no start page there: Android has no Devices page.
      final List<AppPage> phone = pagesFor(AppTarget.mobile);
      expect(startPageIndex('/device', 1, phone), 1);
      expect(
        startPageIndex('/aiPlayground', 0, phone),
        phone.indexWhere((page) => page.route == '/aiPlayground'),
      );
    },
  );

  test(
    'a plain build names no start route, so the camera page stays first',
    () {
      expect(hostedStartRoute, isEmpty);
    },
  );
}
