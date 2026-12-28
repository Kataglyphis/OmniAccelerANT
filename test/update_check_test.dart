@TestOn('vm')
library;

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:omni_accelerant/Pages/AboutMePage/version_section.dart';
import 'package:omni_accelerant/l10n/app_localizations.dart';
import 'package:omni_accelerant/settings/saved_settings.dart';
import 'package:omni_accelerant/src/storage/text_store.dart';
import 'package:omni_accelerant/src/updates/update_check.dart';

const String _omniReleasePage =
    'https://github.com/Kataglyphis/OmniAccelerANT/releases/latest';

class _Memory implements TextStore {
  String? text;

  @override
  Future<String?> read() async => text;

  @override
  Future<void> write(String value) async => text = value;
}

Future<String?> _noRelease(Uri page, Duration timeout) async => null;

UpdateCheck _check(LatestReleaseFetcher latestRelease, {bool enabled = true}) {
  final UpdateCheck check = UpdateCheck(
    installed: '2.3.0',
    latestRelease: latestRelease,
  );
  check.enabled.value = enabled;
  return check;
}

Widget _versionApp(UpdateCheck check, {bool shown = true}) => MaterialApp(
  localizationsDelegates: AppLocalizations.localizationsDelegates,
  supportedLocales: AppLocalizations.supportedLocales,
  home: TickerMode(
    enabled: shown,
    child: Scaffold(body: VersionSection(check: check)),
  ),
);

void main() {
  test('the facade keeps Omni defaults and its exact release URI', () async {
    final UpdateCheck defaults = UpdateCheck();
    expect(defaults.installed, appVersion);
    expect(defaults.latestReleasePage, same(latestReleasePage));
    expect(defaults.latestReleasePage.toString(), _omniReleasePage);
    expect(defaults.requestTimeout, const Duration(seconds: 10));

    (Uri, Duration)? call;
    final UpdateCheck check = UpdateCheck(
      latestRelease: (Uri page, Duration timeout) async {
        call = (page, timeout);
        return null;
      },
    );
    await check.run();
    expect(call, (latestReleasePage, const Duration(seconds: 10)));
  });

  test('the switch is kept between runs', () async {
    final store = _Memory();
    final first = UpdateCheck(latestRelease: _noRelease);
    final saved = await SavedSettingsController.load(store);
    saved.followUpdateCheck(first.enabled);
    expect(first.enabled.value, isTrue);
    first.enabled.value = false;
    await saved.saved;
    final next = UpdateCheck(latestRelease: _noRelease);
    (await SavedSettingsController.load(store)).followUpdateCheck(next.enabled);
    expect(next.enabled.value, isFalse);
  });

  Future<int> show(
    WidgetTester tester,
    String latest, {
    bool enabled = true,
  }) async {
    int asked = 0;
    final check = _check((Uri page, Duration timeout) async {
      asked++;
      return latest;
    }, enabled: enabled);
    await tester.pumpWidget(_versionApp(check));
    await tester.pumpAndSettle();
    return asked;
  }

  testWidgets('a newer version shows its line, the same one does not', (
    tester,
  ) async {
    await show(tester, 'v2.4.0');
    expect(find.text('Version 2.4.0 is out'), findsOne);
    await tester.tap(find.byType(Switch));
    await tester.pumpAndSettle();
    expect(find.text('Version 2.4.0 is out'), findsNothing);

    await tester.pumpWidget(const SizedBox());
    await show(tester, 'v2.3.0');
    expect(find.textContaining('is out'), findsNothing);
    expect(find.text('Version 2.3.0'), findsOne);
  });

  testWidgets('switched off, nothing is asked', (tester) async {
    expect(await show(tester, 'v2.4.0', enabled: false), 0);
    expect(find.textContaining('is out'), findsNothing);
  });

  testWidgets('the download button opens the exact Omni release page', (
    tester,
  ) async {
    final List<String> opened = <String>[];
    const MethodChannel launcher = MethodChannel(
      'plugins.flutter.io/url_launcher',
    );
    final TestDefaultBinaryMessenger messenger =
        tester.binding.defaultBinaryMessenger;
    messenger.setMockMethodCallHandler(launcher, (MethodCall call) async {
      if (call.method == 'launch') {
        opened.add((call.arguments as Map<Object?, Object?>)['url']! as String);
      }
      return true;
    });
    addTearDown(() => messenger.setMockMethodCallHandler(launcher, null));

    await show(tester, 'v2.4.0');
    await tester.tap(find.text('Version 2.4.0 is out'));
    await tester.pumpAndSettle();
    expect(opened, <String>[_omniReleasePage]);
  });

  testWidgets(
    'a failed request retries on the next showing, an answer does not',
    (tester) async {
      int asked = 0;
      final UpdateCheck check = _check((Uri page, Duration timeout) async {
        asked++;
        if (asked == 1) throw StateError('offline');
        return null;
      });

      await tester.pumpWidget(_versionApp(check));
      await tester.pumpAndSettle();
      expect(asked, 1);

      await tester.pumpWidget(_versionApp(check, shown: false));
      await tester.pumpAndSettle();
      await tester.pumpWidget(_versionApp(check));
      await tester.pumpAndSettle();
      expect(asked, 2, reason: 'the error permits an explicit retry');

      await tester.pumpWidget(_versionApp(check, shown: false));
      await tester.pumpAndSettle();
      await tester.pumpWidget(_versionApp(check));
      await tester.pumpAndSettle();
      expect(asked, 2, reason: 'a non-throwing answer remains cached');
    },
  );

  testWidgets('a non-identical replacement checker runs once', (tester) async {
    int firstAsked = 0;
    int secondAsked = 0;
    final UpdateCheck first = _check((Uri page, Duration timeout) async {
      firstAsked++;
      return null;
    });
    final UpdateCheck second = _check((Uri page, Duration timeout) async {
      secondAsked++;
      return 'v2.4.0';
    });

    await tester.pumpWidget(_versionApp(first));
    await tester.pumpAndSettle();
    expect(firstAsked, 1);

    await tester.pumpWidget(_versionApp(second));
    await tester.pumpAndSettle();
    expect(firstAsked, 1);
    expect(secondAsked, 1);
    expect(find.text('Version 2.4.0 is out'), findsOne);
  });
}
