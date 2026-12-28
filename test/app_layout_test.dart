@TestOn('vm')
library;

import 'package:anthology/Pages/ErrorPage/error_page.dart';
import 'package:flutter/foundation.dart' show defaultTargetPlatform;
import 'package:anthology_test_support/app_contracts.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:omni_accelerant/Pages/SpeechToTextPage/speech_to_text_page.dart';
import 'package:omni_accelerant/Pages/omni_screen_configurations.dart';
import 'package:omni_accelerant/app_pages.dart';
import 'package:omni_accelerant/app_target.dart';
import 'package:omni_accelerant/main.dart';
import 'package:omni_accelerant/settings/saved_settings.dart';
import 'package:omni_accelerant/src/storage/text_store.dart';
import 'package:omni_accelerant/src/updates/update_check.dart';

import 'support/fake_update_check.dart';
import 'support/mounted_app.dart';

class _SettingsMemory implements TextStore {
  String? text;

  @override
  Future<String?> read() async => text;

  @override
  Future<void> write(String value) async => text = value;
}

/// Each target's rail, spelled out rather than derived, so a page that moves is a decision this test sees.
const Map<AppTarget, List<String>> _rails = <AppTarget, List<String>>{
  AppTarget.desktop: <String>[
    '/stream',
    '/aiPlayground',
    '/device',
    // Debug and profile builds only, and tests run in debug.
    '/profiling',
    '/aboutMe',
  ],
  AppTarget.web: <String>[
    '/stream',
    '/aiPlayground',
    '/device',
    '/profiling',
    '/aboutMe',
  ],
  AppTarget.hosted: <String>[
    '/stream',
    '/aiPlayground',
    '/device',
    '/profiling',
    '/aboutMe',
  ],
  // TP-W8.7: ObservANT's own page lacks ORT Web, the model mirror and HTTPS, so it has no assistant.
  AppTarget.board: <String>['/stream', '/aboutMe'],
  AppTarget.mobile: <String>[
    '/stream',
    '/aiPlayground',
    '/profiling',
    '/aboutMe',
  ],
};

/// The pages off each target's rail, reached by a switch; dictation joins on Linux.
const Map<AppTarget, List<String>> _subPages = <AppTarget, List<String>>{
  AppTarget.desktop: <String>['/imageDetection'],
  AppTarget.web: <String>['/imageDetection', '/cameraSettings'],
  // The public site has no ObservANT, so no settings for one.
  AppTarget.hosted: <String>['/imageDetection'],
  AppTarget.board: <String>['/cameraSettings'],
  AppTarget.mobile: <String>['/imageDetection'],
};

/// A target's rail, its pages off the rail and a footer page.
List<String> _routes(AppTarget target) => <String>[
  for (final AppPage page in pagesFor(target)) page.route,
  for (final AppPage page in subPagesFor(target)) page.route,
  '/privacyPolicy',
];

App _app(AppTarget target) =>
    App(target: target, updateCheck: fakeUpdateCheck());

void main() {
  test('each target\'s rail is the table filtered by where a page runs', () {
    for (final AppTarget target in AppTarget.values) {
      expect(
        pagesFor(target).map((AppPage page) => page.route),
        _rails[target],
        reason: target.name,
      );
      // Tests run as Android, where no target has dictation.
      expect(
        subPagesFor(target).map((AppPage page) => page.route),
        _subPages[target],
        reason: target.name,
      );
    }
    expect(
      appTargetFor(web: true, platform: TargetPlatform.android),
      AppTarget.web,
    );
    expect(
      appTargetFor(web: true, platform: TargetPlatform.linux, board: true),
      AppTarget.board,
    );
    expect(
      appTargetFor(web: true, platform: TargetPlatform.linux, hosted: true),
      AppTarget.hosted,
    );
    expect(
      appTargetFor(
        web: true,
        platform: TargetPlatform.linux,
        board: true,
        hosted: true,
      ),
      AppTarget.board,
      reason: 'an ObservANT may serve the public site\'s build',
    );
    expect(
      appTargetFor(web: false, platform: TargetPlatform.linux, board: true),
      AppTarget.desktop,
      reason: 'only a page ObservANT serves is the board\'s',
    );
  });

  group('desktop', () {
    registerAppLayoutTests(
      app: () => _app(AppTarget.desktop),
      routes: _routes(AppTarget.desktop),
      // TP-W9.5: both themes meet the tap-target, label and contrast guidelines on every page.
      guidelines: true,
    );
    registerAppNavigationContract(
      app: () => _app(AppTarget.desktop),
      navigationIndex: 2,
      route: '/device',
    );
  });
  group('web', () {
    registerAppLayoutTests(
      app: () => _app(AppTarget.web),
      routes: _routes(AppTarget.web),
      guidelines: true,
    );
  });
  group('hosted', () {
    registerAppLayoutTests(
      app: () => _app(AppTarget.hosted),
      routes: _routes(AppTarget.hosted),
      guidelines: true,
    );
  });
  group('board', () {
    registerAppLayoutTests(
      app: () => _app(AppTarget.board),
      routes: _routes(AppTarget.board),
      guidelines: true,
    );
  });
  group('mobile', () {
    registerAppLayoutTests(
      app: () => _app(AppTarget.mobile),
      routes: _routes(AppTarget.mobile),
    );
  });

  test('the board app hides what ObservANT cannot serve (TP-W8.7)', () {
    final List<String> board = _routes(AppTarget.board);
    expect(board, isNot(contains('/aiPlayground')));
    expect(board, isNot(contains('/imageDetection')));
    expect(board, contains('/cameraSettings'));
  });

  // Tables, not a mounted app: the desktop's live camera page needs the Rust core; the mounted checks inject a target.
  testWidgets(
    'every platform gets the rail and Images route of its target (TP-W9.1)',
    (WidgetTester tester) async {
      final AppTarget target = currentAppTarget;
      expect(target, switch (defaultTargetPlatform) {
        TargetPlatform.linux || TargetPlatform.windows => AppTarget.desktop,
        _ => AppTarget.mobile,
      });
      final OmniScreenConfigurations screens = OmniScreenConfigurations(
        target: target,
      );
      expect(
        screens.getNavRailPagesConfig().map((AppPage page) => page.route),
        _rails[target],
      );
      final bool speech = defaultTargetPlatform == TargetPlatform.linux;
      expect(
        screens.getSubPagesConfig().map((AppPage page) => page.route),
        <String>[..._subPages[target]!, if (speech) '/speechToText'],
      );
      expect(
        screens.getAllValidRoutes(),
        contains('/imageDetection'),
        reason: 'every native app detects in a picture',
      );
      expect(speechToTextAvailable(), speech);
    },
    variant: TargetPlatformVariant.all(),
  );

  testWidgets('App applies the saved opt-out to its selected checker', (
    tester,
  ) async {
    final _SettingsMemory store = _SettingsMemory();
    final SavedSettingsController saved = SavedSettingsController(
      store,
      const SavedSettings(checkForVersions: false),
    );
    int releaseRequests = 0;
    final UpdateCheck check = UpdateCheck(
      latestRelease: (Uri page, Duration timeout) async {
        releaseRequests++;
        return null;
      },
    );
    final GoRouter router = await startApp(
      tester,
      AppTarget.desktop,
      size: const Size(1280, 2000),
      saved: saved,
      updateCheck: check,
    );
    expect(check.enabled.value, isFalse);

    router.go('/aboutMe');
    await settleApp(tester);
    expect(releaseRequests, 0);
    await tester.tap(find.byType(Switch).hitTestable().first);
    await settleApp(tester);
    expect(releaseRequests, 1);
    await saved.saved;
    expect(saved.settings.checkForVersions, isTrue);
    expect(
      (await SavedSettingsController.load(store)).settings.checkForVersions,
      isTrue,
    );

    await stopApp(tester);
    check.enabled.value = false;
    await saved.saved;
    expect(
      saved.settings.checkForVersions,
      isTrue,
      reason: 'a disposed app no longer saves its old checker',
    );
  });

  testWidgets('About retries a failed request when its route is revisited', (
    tester,
  ) async {
    int releaseRequests = 0;
    final UpdateCheck check = UpdateCheck(
      latestRelease: (Uri page, Duration timeout) async {
        releaseRequests++;
        if (releaseRequests == 1) throw StateError('offline');
        return null;
      },
    );
    final GoRouter router = await startApp(
      tester,
      AppTarget.desktop,
      updateCheck: check,
    );

    router.go('/aboutMe');
    await settleApp(tester);
    expect(releaseRequests, 1);
    router.go('/stream');
    await settleApp(tester);
    router.go('/aboutMe');
    await settleApp(tester);
    expect(releaseRequests, 2, reason: 'the retained page retries its error');

    router.go('/stream');
    await settleApp(tester);
    router.go('/aboutMe');
    await settleApp(tester);
    expect(releaseRequests, 2, reason: 'the successful answer stays cached');
    await stopApp(tester);
  });

  testWidgets('replacing the injected checker replaces its retained routes', (
    tester,
  ) async {
    int firstRequests = 0;
    int secondRequests = 0;
    final UpdateCheck first = fakeUpdateCheck(onFetch: () => firstRequests++);
    final UpdateCheck second = fakeUpdateCheck(onFetch: () => secondRequests++);
    final GoRouter oldRouter = await startApp(
      tester,
      AppTarget.desktop,
      updateCheck: first,
    );
    oldRouter.go('/aboutMe');
    await settleApp(tester);
    expect(firstRequests, 1);

    final GoRouter newRouter = await startApp(
      tester,
      AppTarget.desktop,
      updateCheck: second,
    );
    expect(newRouter, isNot(same(oldRouter)));
    newRouter.go('/aboutMe');
    await settleApp(tester);
    expect(firstRequests, 1, reason: 'the old retained route is gone');
    expect(secondRequests, 1);
    await stopApp(tester);
  });

  for (final AppTarget target in AppTarget.values) {
    testWidgets(
      'the ${target.name} app shows only its pages and routes no other (TP-W9.1)',
      (WidgetTester tester) async {
        int releaseRequests = 0;
        final GoRouter router = await startApp(
          tester,
          target,
          size: const Size(360, 800),
          updateCheck: fakeUpdateCheck(onFetch: () => releaseRequests++),
        );

        final NavigationBar bar = tester.widget<NavigationBar>(
          find.byType(NavigationBar),
        );
        expect(bar.destinations, hasLength(_rails[target]!.length));
        for (final AppPage(:String route) in appPages) {
          router.go(route);
          await settleApp(tester);
          expect(
            find.byType(ErrorPage),
            _routes(target).contains(route) ? findsNothing : findsWidgets,
            reason: route,
          );
        }
        router.go('/stream');
        await settleApp(tester);
        router.go('/aboutMe');
        await settleApp(tester);
        expect(
          releaseRequests,
          1,
          reason: 'one fake request across repeated About visits',
        );
        await stopApp(tester);
      },
    );
  }
}
