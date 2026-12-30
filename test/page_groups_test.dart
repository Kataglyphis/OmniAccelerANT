// The pages in each target's mounted app: their modes, rail entry, heading and addresses, and where the blog's old ones lead.
@TestOn('vm')
library;

import 'package:anthology/Pages/ErrorPage/error_page.dart';
import 'package:anthology/app_attributes_scope.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:omni_accelerant/Pages/AboutMePage/about_me_page.dart';
import 'package:omni_accelerant/app_target.dart';

import 'support/mounted_app.dart';

/// What the camera's switch says on each target and where each word leads, spelled out rather than derived.
const Map<AppTarget, Map<String, String>> _cameraModes =
    <AppTarget, Map<String, String>>{
      AppTarget.desktop: <String, String>{
        'Live': '/stream',
        'Photo': '/imageDetection',
      },
      AppTarget.web: <String, String>{
        'Live': '/stream',
        'Photo': '/imageDetection',
        'Settings': '/cameraSettings',
      },
      // The public site has no ObservANT whose settings it could change.
      AppTarget.hosted: <String, String>{
        'Live': '/stream',
        'Photo': '/imageDetection',
      },
      // ObservANT's own page runs no model in the browser.
      AppTarget.board: <String, String>{
        'Live': '/stream',
        'Settings': '/cameraSettings',
      },
      AppTarget.mobile: <String, String>{
        'Live': '/stream',
        'Photo': '/imageDetection',
      },
    };

/// The addresses the app served while the blog was part of it.
const List<String> _oldBlogAddresses = <String>[
  '/landingPage',
  '/aiBlog',
  '/aiBlog2',
  '/rendering',
  '/blockEntries',
];

/// A phone, a window with the rail, and one with the extended rail.
const List<Size> _windows = <Size>[
  Size(360, 800),
  Size(1100, 900),
  Size(1600, 900),
];

void main() {
  for (final AppTarget target in AppTarget.values) {
    final Map<String, String> camera = _cameraModes[target]!;

    group('${target.name}:', () {
      testWidgets('one tap leads to each camera mode and back', (tester) async {
        final GoRouter router = await startApp(tester, target);
        void expectPage(String mode) {
          expect(addressOf(router), camera[mode], reason: mode);
          expect(modesOffered(tester, 'cameraMode'), camera.keys, reason: mode);
          expect(chosenMode(tester, 'cameraMode'), mode);
          expect(headingsOnScreen(tester), <String>['Camera'], reason: mode);
          expect(markedEntry(tester, target), '/stream', reason: mode);
          expect(tester.takeException(), isNull, reason: mode);
        }

        expectPage('Live');
        final List<String> modes = camera.keys.toList();
        for (final String mode in <String>[
          ...modes.skip(1),
          ...modes.reversed.skip(1),
        ]) {
          await tapMode(tester, 'cameraMode', mode);
          expectPage(mode);
        }
        await stopApp(tester);
      });

      for (final String address in camera.values.skip(1)) {
        for (final Size window in _windows) {
          testWidgets(
            '$address marks Camera at ${window.width.toInt()} px, opened first or later',
            (tester) async {
              final GoRouter router = await startApp(
                tester,
                target,
                size: window,
                at: address,
              );
              expect(addressOf(router), address);
              expect(markedEntry(tester, target), '/stream');
              // From another entry: a page that names none keeps the one it was opened from.
              for (final (String go, String marked) in <(String, String)>[
                ('/aboutMe', '/aboutMe'),
                (address, '/stream'),
              ]) {
                router.go(go);
                await settleApp(tester, const Duration(milliseconds: 50));
                expect(addressOf(router), go);
                expect(markedEntry(tester, target), marked, reason: go);
              }
              await stopApp(tester);
            },
          );
        }
      }

      testWidgets(
        'every page it routes is listed, and every listed one routed',
        (tester) async {
          final GoRouter router = await startApp(tester, target);
          final shell =
              router.configuration.routes.single as StatefulShellRoute;
          final List<String> routed = <String>[
            for (final StatefulShellBranch branch in shell.branches)
              for (final RouteBase route in branch.routes)
                (route as GoRoute).path,
          ];
          final screens = AppAttributesScope.maybeOf(
            tester.element(find.byType(AppBar).first),
          )!.screenConfigurations;
          // The shared router sends an address that is routed but not listed to the error page.
          expect(routed, unorderedEquals(screens.getAllValidRoutes()));
          expect(routed.toSet(), hasLength(routed.length));
          final List<String> rail = <String>[
            for (final page in screens.getNavRailPagesConfig())
              page.getRoutingName(),
          ];
          expect(
            routed.take(rail.length),
            rail,
            reason: 'the shell takes a place in this list for one on the rail',
          );
          await stopApp(tester);
        },
      );

      testWidgets('an old blog address leads to About me in the open app', (
        tester,
      ) async {
        final GoRouter router = await startApp(tester, target);
        for (final String old in _oldBlogAddresses) {
          router.go('/stream');
          await settleApp(tester, const Duration(milliseconds: 50));
          expect(addressOf(router), '/stream');
          router.go(old);
          await settleApp(tester, const Duration(milliseconds: 50));
          _expectAboutMe(tester, router, target, reason: old);
        }
        router.go('/noSuchPage');
        await settleApp(tester, const Duration(milliseconds: 50));
        expect(
          find.byType(ErrorPage),
          findsOneWidget,
          reason: 'only a former page has a new place',
        );
        await stopApp(tester);
      });

      for (final String old in _oldBlogAddresses) {
        testWidgets('a link to $old opens the app on About me', (tester) async {
          final GoRouter router = await startApp(tester, target, at: old);
          _expectAboutMe(tester, router, target, reason: old);
          await stopApp(tester);
        });
      }

      testWidgets('the former address of dictation leads to the assistant', (
        tester,
      ) async {
        final GoRouter router = await startApp(
          tester,
          target,
          at: '/speechToText',
        );
        // A board has no assistant; there it is an address like any other that nobody serves.
        final bool served = target != AppTarget.board;
        expect(find.byType(ErrorPage), served ? findsNothing : findsOneWidget);
        if (served) expect(addressOf(router), '/aiPlayground');
        await stopApp(tester);
      });

      if (target != AppTarget.board) {
        // On the VM no core runs a model, so the chat stands alone, as on an Android without the chain GenAI.
        testWidgets('the assistant without an agent has a heading, no switch', (
          tester,
        ) async {
          await startApp(tester, target, at: '/aiPlayground');
          expect(headingsOnScreen(tester), <String>['Assistant']);
          expect(modeSwitch('aiMode'), findsNothing);
          expect(markedEntry(tester, target), '/aiPlayground');
          await stopApp(tester);
        });
      }
    });
  }

  for (final (
        double width,
        String name,
        Locale locale,
        String heading,
        List<String> modes,
      )
      in const <(double, String, Locale, String, List<String>)>[
        (
          320,
          'German',
          Locale('de'),
          'Kamera',
          <String>['Live', 'Foto', 'Einstellungen'],
        ),
        (
          360,
          'German',
          Locale('de'),
          'Kamera',
          <String>['Live', 'Foto', 'Einstellungen'],
        ),
        (
          320,
          'French',
          Locale('fr'),
          'Caméra',
          <String>['Direct', 'Photo', 'Réglages'],
        ),
      ]) {
    testWidgets(
      'a $name phone of ${width.toInt()} px keeps each of three camera modes on one line',
      (tester) async {
        final GoRouter router = await startApp(
          tester,
          AppTarget.web,
          size: Size(width, 800),
          locale: locale,
        );
        for (final String address in _cameraModes[AppTarget.web]!.values) {
          router.go(address);
          await settleApp(tester, const Duration(milliseconds: 50));
          expect(headingsOnScreen(tester), <String>[heading]);
          expect(modesOffered(tester, 'cameraMode'), modes);
          expectWordsOnOneLine(tester, 'cameraMode');
          expect(tester.takeException(), isNull, reason: address);
        }
        await stopApp(tester);
      },
    );
  }
}

void _expectAboutMe(
  WidgetTester tester,
  GoRouter router,
  AppTarget target, {
  required String reason,
}) {
  expect(addressOf(router), '/aboutMe', reason: reason);
  expect(find.byType(AboutMePage), findsOneWidget, reason: reason);
  expect(find.byType(ErrorPage), findsNothing, reason: reason);
  expect(markedEntry(tester, target), '/aboutMe', reason: reason);
}
