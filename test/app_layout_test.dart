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

import 'support/mounted_app.dart';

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
      app: () => const App(target: AppTarget.desktop),
      routes: _routes(AppTarget.desktop),
      // TP-W9.5: both themes meet the tap-target, label and contrast guidelines on every page.
      guidelines: true,
    );
    registerAppNavigationContract(
      app: () => const App(target: AppTarget.desktop),
      navigationIndex: 2,
      route: '/device',
    );
  });
  group('web', () {
    registerAppLayoutTests(
      app: () => const App(target: AppTarget.web),
      routes: _routes(AppTarget.web),
      guidelines: true,
    );
  });
  group('hosted', () {
    registerAppLayoutTests(
      app: () => const App(target: AppTarget.hosted),
      routes: _routes(AppTarget.hosted),
      guidelines: true,
    );
  });
  group('board', () {
    registerAppLayoutTests(
      app: () => const App(target: AppTarget.board),
      routes: _routes(AppTarget.board),
      guidelines: true,
    );
  });
  group('mobile', () {
    registerAppLayoutTests(
      app: () => const App(target: AppTarget.mobile),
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

  for (final AppTarget target in AppTarget.values) {
    testWidgets(
      'the ${target.name} app shows only its pages and routes no other (TP-W9.1)',
      (WidgetTester tester) async {
        final GoRouter router = await startApp(
          tester,
          target,
          size: const Size(360, 800),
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
        await stopApp(tester);
      },
    );
  }
}
