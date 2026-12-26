@TestOn('vm')
library;

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:omni_accelerant/Pages/AboutMePage/version_section.dart';
import 'package:omni_accelerant/l10n/app_localizations.dart';
import 'package:omni_accelerant/settings/saved_settings.dart';
import 'package:omni_accelerant/src/storage/text_store.dart';
import 'package:omni_accelerant/src/updates/latest_release_io.dart'
    show releaseTagOf;
import 'package:omni_accelerant/src/updates/update_check.dart';

class _Memory implements TextStore {
  String? text;

  @override
  Future<String?> read() async => text;

  @override
  Future<void> write(String value) async => text = value;
}

void main() {
  test('only a higher version is newer', () {
    expect(isNewerVersion('v2.3.1', '2.3.0'), isTrue);
    expect(isNewerVersion('v2.10.0', '2.9.9'), isTrue);
    expect(isNewerVersion('v3.0.0', '2.9.9'), isTrue);
    for (final String offered in <String>['v2.3.0', 'v2.2.9', 'v1.9.9', 'x']) {
      expect(isNewerVersion(offered, '2.3.0'), isFalse, reason: offered);
    }
  });

  test('the tag comes from the address GitHub leads to', () {
    const String releases = 'https://github.com/a/b/releases';
    expect(releaseTagOf('$releases/tag/v2.3.1'), 'v2.3.1');
    expect(releaseTagOf(releases), isNull);
    expect(releaseTagOf(null), isNull);
  });

  test('an answer is asked for once, a failed question again', () async {
    int asked = 0;
    final check = UpdateCheck(
      installed: '2.3.0',
      latestRelease: () async =>
          ++asked == 1 ? throw StateError('offline') : 'v2.4.0',
    );
    await check.run();
    expect(check.newer.value, isNull);
    await check.run();
    await check.run();
    expect((asked, check.newer.value), (2, '2.4.0'));
  });

  test('the switch is kept between runs', () async {
    final store = _Memory();
    final first = UpdateCheck(latestRelease: () async => null);
    final saved = await SavedSettingsController.load(store);
    saved.followUpdateCheck(first.enabled);
    expect(first.enabled.value, isTrue);
    first.enabled.value = false;
    await saved.saved;
    final next = UpdateCheck(latestRelease: () async => null);
    (await SavedSettingsController.load(store)).followUpdateCheck(next.enabled);
    expect(next.enabled.value, isFalse);
  });

  Future<int> show(
    WidgetTester tester,
    String latest, {
    bool enabled = true,
  }) async {
    int asked = 0;
    final check = UpdateCheck(
      installed: '2.3.0',
      latestRelease: () async {
        asked++;
        return latest;
      },
    )..enabled.value = enabled;
    await tester.pumpWidget(
      MaterialApp(
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: Scaffold(body: VersionSection(check: check)),
      ),
    );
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
}
