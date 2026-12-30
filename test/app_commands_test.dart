// The command palette in the mounted app: what each target offers, and that a command opens its page.
@TestOn('vm')
library;

import 'package:anthology/Widgets/CommandPalette/command_palette.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:omni_accelerant/CommandPalette/app_commands.dart';
import 'package:omni_accelerant/Pages/AiPlaygroundPage/ai_page_frame.dart';
import 'package:omni_accelerant/app_target.dart';

import 'support/mounted_app.dart';

/// What the palette offers for the pages of each target's rail, spelled out: a group with one mode is one command. On
/// the VM no core runs a model, so the assistant is the chat alone; `page_groups_desktop_test.dart` has its modes.
const Map<AppTarget, Map<String, String>> _pages =
    <AppTarget, Map<String, String>>{
      AppTarget.desktop: <String, String>{
        'Camera: Live': '/stream',
        'Camera: Photo': '/imageDetection',
        'Assistant': '/aiPlayground',
        'Devices': '/device',
        'Profiling': '/profiling',
        'About me': '/aboutMe',
      },
      AppTarget.web: <String, String>{
        'Camera: Live': '/stream',
        'Camera: Photo': '/imageDetection',
        'Camera: Settings': '/cameraSettings',
        'Assistant': '/aiPlayground',
        'Devices': '/device',
        'Profiling': '/profiling',
        'About me': '/aboutMe',
      },
      AppTarget.hosted: <String, String>{
        'Camera: Live': '/stream',
        'Camera: Photo': '/imageDetection',
        'Assistant': '/aiPlayground',
        'Devices': '/device',
        'Profiling': '/profiling',
        'About me': '/aboutMe',
      },
      AppTarget.board: <String, String>{
        'Camera: Live': '/stream',
        'Camera: Settings': '/cameraSettings',
        'About me': '/aboutMe',
      },
      AppTarget.mobile: <String, String>{
        'Camera: Live': '/stream',
        'Camera: Photo': '/imageDetection',
        'Assistant': '/aiPlayground',
        'Profiling': '/profiling',
        'About me': '/aboutMe',
      },
    };

/// The words a page was found by before it moved into its group, and where they still lead.
const Map<String, String> _oldNames = <String, String>{
  'stream': '/stream',
  'images': '/imageDetection',
  'bilder': '/imageDetection',
  'ai': '/aiPlayground',
  'ki': '/aiPlayground',
  'ki-spielwiese': '/aiPlayground',
  'chat': '/aiPlayground',
  'playground': '/aiPlayground',
  'spielwiese': '/aiPlayground',
};

Future<(List<PaletteCommand>, GoRouter)> _start(
  WidgetTester tester,
  AppTarget target, {
  Size size = const Size(1100, 900),
  Locale locale = const Locale('en'),
}) async {
  addTearDown(() => aiModeShown.value = AiMode.chat);
  final GoRouter router = await startApp(
    tester,
    target,
    size: size,
    locale: locale,
  );
  final BuildContext context = tester.element(find.byType(CommandPalette));
  return (appCommands(context, router), router);
}

void main() {
  for (final MapEntry(key: AppTarget target, value: Map<String, String> pages)
      in _pages.entries) {
    testWidgets(
      '${target.name}: one command per mode, and each opens its page',
      (tester) async {
        final (commands, router) = await _start(tester, target);
        expect(<String, String?>{
          for (final c in commands.take(pages.length)) c.title: c.detail,
        }, pages);
        expectOneCommandEach(commands);
        for (final command in commands.take(pages.length)) {
          command.run();
          await settleApp(tester, const Duration(milliseconds: 50));
          expect(addressOf(router), command.detail, reason: command.title);
        }
        // One command per language but the one the app speaks.
        for (final (String word, int found) in <(String, int)>[
          ('docs', 1),
          ('theme', 1),
          ('language', 2),
        ]) {
          expect(
            filterCommands(commands, word),
            hasLength(found),
            reason: word,
          );
        }
        for (final MapEntry(key: name, value: address) in _oldNames.entries) {
          expect(
            filterCommands(commands, name).map((c) => c.detail),
            pages.containsValue(address)
                ? contains(address)
                : isNot(contains(address)),
            reason: name,
          );
        }
        await stopApp(tester);
      },
    );

    for (final (String name, String code, String first)
        in <(String, String, String)>[
          ('German', 'de', 'Kamera: Live'),
          ('French', 'fr', 'Caméra: Direct'),
        ]) {
      testWidgets('${target.name}: no two $name commands say the same', (
        tester,
      ) async {
        final (commands, _) = await _start(
          tester,
          target,
          locale: Locale(code),
        );
        expect(commands.first.title, first);
        expectOneCommandEach(commands);
        await stopApp(tester);
      });
    }
  }

  testWidgets(
    "a phone's one Assistant command opens the chat after the agent",
    (tester) async {
      final (commands, router) = await _start(tester, AppTarget.mobile);
      aiModeShown.value = AiMode.agent;
      commands.singleWhere((c) => c.title == 'Assistant').run();
      await settleApp(tester);
      expect(addressOf(router), '/aiPlayground');
      expect(aiModeShown.value, AiMode.chat);
      await stopApp(tester);
    },
  );

  testWidgets('a footer page opens from the palette', (tester) async {
    final (commands, router) = await _start(tester, AppTarget.hosted);
    filterCommands(commands, '/imprint').single.run();
    await settleApp(tester);
    expect(addressOf(router), '/imprint');
    await stopApp(tester);
  });

  testWidgets("a phone's bar has the search in place of the documentation", (
    tester,
  ) async {
    await _start(tester, AppTarget.hosted, size: const Size(390, 844));
    final Finder bar = find.byType(AppBar).first;
    expect(
      find.descendant(of: bar, matching: find.byIcon(Icons.search)),
      findsOneWidget,
    );
    // Both would cut the app's name short; the palette lists the documentation.
    expect(
      find.descendant(of: bar, matching: find.byIcon(Icons.menu_book_outlined)),
      findsNothing,
    );
    await stopApp(tester);
  });

  testWidgets('the app bar and Ctrl+K open the palette', (tester) async {
    await _start(tester, AppTarget.hosted);
    final Finder field = find.descendant(
      of: find.byType(CommandPalette),
      matching: find.byWidgetPredicate((w) => w is TextField && w.autofocus),
    );
    await tester.tap(find.byIcon(Icons.search).first);
    await tester.pump();
    expect(field, findsOneWidget);
    await tester.sendKeyEvent(LogicalKeyboardKey.escape);
    await tester.pump();
    expect(field, findsNothing);
    await tester.sendKeyDownEvent(LogicalKeyboardKey.controlLeft);
    await tester.sendKeyEvent(LogicalKeyboardKey.keyK);
    await tester.sendKeyUpEvent(LogicalKeyboardKey.controlLeft);
    await tester.pump();
    expect(field, findsOneWidget);
    await stopApp(tester);
  });
}
