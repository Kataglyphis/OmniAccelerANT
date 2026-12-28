// About me in the mounted app: the way to the owner's blog, which left this app.
@TestOn('vm')
library;

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:omni_accelerant/app_target.dart';
import 'package:url_launcher/link.dart';

import 'support/mounted_app.dart';

const MethodChannel _launcher = MethodChannel(
  'plugins.flutter.io/url_launcher',
);

void main() {
  for (final (Locale locale, String words) in const <(Locale, String)>[
    (Locale('en'), 'Read my blog'),
    (Locale('de'), 'Zu meinem Blog'),
  ]) {
    testWidgets(
      'a phone shows "$words" without scrolling, and it opens the blog outside the app',
      (tester) async {
        final List<Object?> opened = <Object?>[];
        tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
          _launcher,
          (call) async {
            opened.add((call.arguments as Map<Object?, Object?>)['url']);
            return true;
          },
        );
        addTearDown(
          () => tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
            _launcher,
            null,
          ),
        );
        const Size phone = Size(360, 800);
        await startApp(
          tester,
          AppTarget.web,
          size: phone,
          at: '/aboutMe',
          locale: locale,
        );
        final Finder button = find.widgetWithText(FilledButton, words);
        final Link link = tester.widget<Link>(
          find.ancestor(of: button, matching: find.byType(Link)),
        );
        expect(link.uri, Uri.parse('https://jonasheinle.de/#/landingPage'));
        expect(link.target, LinkTarget.blank);
        final double bar = tester.getTopLeft(find.byType(NavigationBar)).dy;
        expect(tester.getRect(button).bottom, lessThanOrEqualTo(bar));
        await tester.tap(button);
        await tester.pump();
        expect(opened, contains('https://jonasheinle.de/#/landingPage'));
        await stopApp(tester);
      },
    );
  }
}
