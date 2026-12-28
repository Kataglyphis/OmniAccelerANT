import 'package:anthology/Testing/real_fonts.dart';
import 'package:anthology/Widgets/CommandPalette/command_palette.dart';
import 'package:anthology/constants.dart';
import 'package:flutter/services.dart' show rootBundle;
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:omni_accelerant/app_pages.dart';
import 'package:omni_accelerant/app_target.dart';
import 'package:omni_accelerant/main.dart';
import 'package:omni_accelerant/settings/saved_settings.dart';
import 'package:omni_accelerant/src/updates/update_check.dart';

import 'fake_update_check.dart';
import 'page_checks.dart';

export 'page_checks.dart';

/// Real time for what a page reads off the disk, then the frames that show it.
Future<void> settleApp(
  WidgetTester tester, [
  Duration reading = const Duration(milliseconds: 500),
]) async {
  await tester.runAsync(() => Future<void>.delayed(reading));
  for (int i = 0; i < 5; i++) {
    await tester.pump(const Duration(milliseconds: 100));
  }
}

/// The app of [target] in a window of [size], opened at the address [at] as a link from outside does. Its update checker
/// asks no network.
Future<GoRouter> startApp(
  WidgetTester tester,
  AppTarget target, {
  Size size = const Size(1100, 900),
  String at = '/',
  Locale locale = const Locale('en'),
  SavedSettingsController? saved,
  UpdateCheck? updateCheck,
}) async {
  await tester.runAsync(loadAnthologyFonts);
  tester.view
    ..physicalSize = size
    ..devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  tester.platformDispatcher
    ..defaultRouteNameTestValue = at
    ..localesTestValue = <Locale>[locale];
  addTearDown(tester.platformDispatcher.clearAllTestValues);
  // A file read under an earlier test's clock never arrives in this one.
  rootBundle.clear();
  await tester.runAsync(() async {
    await tester.pumpWidget(
      App(
        target: target,
        saved: saved,
        updateCheck: updateCheck ?? fakeUpdateCheck(),
      ),
    );
    // The settings load off the disk, which only real time lets finish.
    for (int i = 0; i < 250 && find.byType(AppBar).evaluate().isEmpty; i++) {
      await Future<void>.delayed(const Duration(milliseconds: 20));
      await tester.pump();
    }
  });
  await settleApp(tester, const Duration(milliseconds: 50));
  return GoRouter.of(tester.element(find.byType(AppBar).first));
}

/// Takes the app down and lets the timers of its animated images and its visibility detectors lapse.
Future<void> stopApp(WidgetTester tester) async {
  await tester.pumpWidget(const SizedBox());
  // The cache's keep-alive listener would keep an animated image, such as the error page's, scheduling frames.
  imageCache
    ..clear()
    ..clearLiveImages();
  for (int i = 0; i < 60; i++) {
    await tester.pump(const Duration(milliseconds: 100));
  }
}

/// The address [router] shows, without its query.
String addressOf(GoRouter router) =>
    router.routerDelegate.currentConfiguration.uri.path;

/// The address of the entry that is marked on [target]'s rail, or on its bar in a narrow window; null for none.
String? markedEntry(WidgetTester tester, AppTarget target) {
  final bool rail = tester.view.physicalSize.width > mediumWidthBreakpoint;
  final int? index = rail
      ? tester.widget<NavigationRail>(find.byType(NavigationRail)).selectedIndex
      : tester.widget<NavigationBar>(find.byType(NavigationBar)).selectedIndex;
  return index == null ? null : pagesFor(target)[index].route;
}

/// Taps [mode] on the switch [key] and lets its page come up.
Future<void> tapMode(WidgetTester tester, String key, String mode) async {
  await tester.tap(
    find.descendant(of: modeSwitch(key), matching: find.text(mode)),
  );
  await settleApp(tester, const Duration(milliseconds: 50));
}

/// No two commands share a title or an address; the agent shares the chat's page and therefore names no address.
void expectOneCommandEach(List<PaletteCommand> commands) {
  final List<String> titles = <String>[for (final c in commands) c.title];
  expect(titles.toSet(), hasLength(titles.length), reason: '$titles');
  final List<String> addresses = <String>[
    for (final c in commands)
      if (c.detail case final String detail when detail.startsWith('/')) detail,
  ];
  expect(addresses.toSet(), hasLength(addresses.length), reason: '$addresses');
}
