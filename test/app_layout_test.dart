@TestOn('vm')
library;

import 'package:anthology/Pages/ErrorPage/error_page.dart';
import 'package:anthology/Testing/real_fonts.dart';
import 'package:flutter/foundation.dart' show defaultTargetPlatform;
import 'package:anthology_test_support/app_contracts.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:omni_accelerant/Pages/ImageDetectionPage/image_detection_page.dart';
import 'package:omni_accelerant/Pages/SpeechToTextPage/speech_to_text_page.dart';
import 'package:omni_accelerant/Pages/omni_screen_configurations.dart';
import 'package:omni_accelerant/app_pages.dart';
import 'package:omni_accelerant/app_target.dart';
import 'package:omni_accelerant/main.dart';

/// Each target's rail, spelled out rather than derived, so a page that moves is a decision this test sees.
const Map<AppTarget, List<String>> _rails = <AppTarget, List<String>>{
  AppTarget.desktop: <String>[
    '/stream',
    '/device',
    '/aiPlayground',
    // Debug and profile builds only, and tests run in debug.
    '/profiling',
    '/landingPage',
    '/aboutMe',
  ],
  AppTarget.web: <String>[
    '/stream',
    '/cameraSettings',
    '/device',
    '/aiPlayground',
    '/profiling',
    '/landingPage',
    '/aboutMe',
  ],
  // The public site has no ObservANT, so no settings for one; its /stream is the visitor's own camera.
  AppTarget.hosted: <String>[
    '/stream',
    '/device',
    '/aiPlayground',
    '/profiling',
    '/landingPage',
    '/aboutMe',
  ],
  // TP-W8.7: ObservANT's own page lacks ORT Web, the model mirror and HTTPS, so no AI or Images page.
  AppTarget.board: <String>[
    '/stream',
    '/cameraSettings',
    '/landingPage',
    '/aboutMe',
  ],
  AppTarget.mobile: <String>[
    '/stream',
    '/aiPlayground',
    '/profiling',
    '/landingPage',
    '/aboutMe',
  ],
};

/// A target's rail, its Images page where it runs one, a footer page and a blog post.
List<String> _routes(AppTarget target) => <String>[
  for (final AppPage page in pagesFor(target)) page.route,
  if (imageDetectionTargets.contains(target)) imageDetectionRoute,
  if (speechToTextAvailableFor(target, defaultTargetPlatform))
    speechToTextRoute,
  '/privacyPolicy',
  '/aiBlog',
];

Future<void> _settle(WidgetTester tester) async {
  await tester.runAsync(
    () => Future<void>.delayed(const Duration(milliseconds: 500)),
  );
  for (int i = 0; i < 5; i++) {
    await tester.pump(const Duration(milliseconds: 100));
  }
}

void main() {
  test('each target\'s rail is the table filtered by where a page runs', () {
    for (final AppTarget target in AppTarget.values) {
      expect(
        pagesFor(target).map((AppPage page) => page.route),
        _rails[target],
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
      navigationIndex: 1,
      route: pagesFor(AppTarget.desktop)[1].route,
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
    expect(board, isNot(contains(imageDetectionRoute)));
    expect(board, contains('/cameraSettings'));
  });

  // Tables, not a mounted app: the desktop Stream page needs the Rust core; the mounted checks inject a target.
  testWidgets(
    'every platform gets the rail and Images route of its target (TP-W9.1)',
    (WidgetTester tester) async {
      final AppTarget target = currentAppTarget;
      expect(target, switch (defaultTargetPlatform) {
        TargetPlatform.linux || TargetPlatform.windows => AppTarget.desktop,
        _ => AppTarget.mobile,
      });
      final OmniScreenConfigurations screens = OmniScreenConfigurations(
        blogPageConfigs: const [],
        target: target,
      );
      expect(
        screens.getNavRailPagesConfig().map((AppPage page) => page.route),
        _rails[target],
      );
      final bool images = screens.getDataPagesConfig().any(
        (config) => config.getRoutingName() == imageDetectionRoute,
      );
      expect(images, isTrue, reason: 'every native app detects in a picture');
      expect(imageDetectionAvailable(), images);
      final bool speech = screens.getDataPagesConfig().any(
        (config) => config.getRoutingName() == speechToTextRoute,
      );
      expect(speech, speechToTextAvailableFor(target, defaultTargetPlatform));
      expect(speechToTextAvailable(), speech);
    },
    variant: TargetPlatformVariant.all(),
  );

  for (final AppTarget target in AppTarget.values) {
    testWidgets(
      'the ${target.name} app shows only its pages and routes no other (TP-W9.1)',
      (WidgetTester tester) async {
        await tester.runAsync(loadAnthologyFonts);
        tester.view.physicalSize = const Size(360, 800);
        tester.view.devicePixelRatio = 1;
        addTearDown(tester.view.reset);
        await tester.runAsync(() async {
          await tester.pumpWidget(App(target: target));
          await Future<void>.delayed(const Duration(seconds: 1));
        });
        await _settle(tester);

        final NavigationBar bar = tester.widget<NavigationBar>(
          find.byType(NavigationBar),
        );
        expect(bar.destinations, hasLength(_rails[target]!.length));
        final GoRouter router = GoRouter.of(
          tester.element(find.byType(Scaffold).first),
        );
        for (final String route in <String>[
          for (final AppPage page in appPages) page.route,
          imageDetectionRoute,
          speechToTextRoute,
        ]) {
          router.go(route);
          await _settle(tester);
          expect(
            find.byType(ErrorPage),
            _routes(target).contains(route) ? findsNothing : findsWidgets,
            reason: route,
          );
        }
        await tester.pumpWidget(const SizedBox());
        // The landing page's GIF keeps scheduling frames through the cache's keep-alive listener.
        imageCache
          ..clear()
          ..clearLiveImages();
        for (int i = 0; i < 60; i++) {
          await tester.pump(const Duration(milliseconds: 100));
        }
      },
    );
  }
}
