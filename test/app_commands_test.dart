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
import 'package:omni_accelerant/main.dart';

import 'support/fake_update_check.dart';

Future<void> _settle(WidgetTester tester) async {
  await tester.runAsync(
    () => Future<void>.delayed(const Duration(milliseconds: 500)),
  );
  for (int i = 0; i < 5; i++) {
    await tester.pump(const Duration(milliseconds: 100));
  }
}

/// Takes the app down and lets its animated images' and visibility timers lapse.
Future<void> _stop(WidgetTester tester) async {
  await tester.pumpWidget(const SizedBox());
  imageCache
    ..clear()
    ..clearLiveImages();
  for (int i = 0; i < 60; i++) {
    await tester.pump(const Duration(milliseconds: 100));
  }
}

Future<(List<PaletteCommand>, GoRouter)> _start(
  WidgetTester tester,
  AppTarget target,
) async {
  addTearDown(() => aiAgentShown.value = false);
  // The settings load off the disk, which only real time lets finish.
  await tester.runAsync(() async {
    await tester.pumpWidget(
      App(target: target, updateCheck: fakeUpdateCheck()),
    );
    await Future<void>.delayed(const Duration(seconds: 1));
  });
  await _settle(tester);
  final BuildContext context = tester.element(find.byType(CommandPalette));
  final GoRouter router = GoRouter.of(
    tester.element(find.byType(AppBar).first),
  );
  return (appCommands(context, router), router);
}

void main() {
  testWidgets('the public site offers its pages, AI modes and switches', (
    tester,
  ) async {
    final (commands, router) = await _start(tester, AppTarget.hosted);
    final List<String?> details = commands.map((c) => c.detail).toList();
    expect(
      details,
      containsAll(<String>['/stream', '/aiPlayground', '/imprint']),
    );
    expect(details, isNot(contains('/cameraSettings')));
    expect(commands.map((c) => c.icon), contains(AiMode.images.icon));
    expect(commands.map((c) => c.icon), isNot(contains(AiMode.speech.icon)));
    expect(filterCommands(commands, 'docs'), hasLength(1));
    expect(filterCommands(commands, 'theme'), hasLength(1));
    expect(filterCommands(commands, 'language'), hasLength(1));

    filterCommands(commands, '/imprint').single.run();
    await _settle(tester);
    expect(router.routerDelegate.currentConfiguration.uri.path, '/imprint');
    await _stop(tester);
  });

  testWidgets('a board offers no AI mode', (tester) async {
    final (commands, _) = await _start(tester, AppTarget.board);
    expect(commands.map((c) => c.icon), isNot(contains(AiMode.chat.icon)));
    expect(commands.map((c) => c.detail), contains('/cameraSettings'));
    await _stop(tester);
  });

  testWidgets("a phone's bar has the search in place of the documentation", (
    tester,
  ) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await _start(tester, AppTarget.hosted);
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
    await _stop(tester);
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
    await _stop(tester);
  });
}
