// The app's own start without its Rust library, or with one that is no library: a window says so instead of staying empty.
@TestOn('vm')
library;

import 'dart:io';
import 'dart:ui' show ErrorCallback;

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:omni_accelerant/main.dart' as app;
import 'package:omni_accelerant/src/boot/start_failure.dart';

import 'support/clipboard.dart';

final String _library = Platform.isWindows ? 'oxidant.dll' : 'liboxidant.so';

/// Starts the app in [folder], where the loader looks first, and keeps its support files there too.
Future<void> _start(
  WidgetTester tester,
  Directory folder,
  Locale locale,
) async {
  const MethodChannel paths = MethodChannel('plugins.flutter.io/path_provider');
  tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
    paths,
    (_) async => folder.path,
  );
  tester.platformDispatcher.localesTestValue = <Locale>[locale];
  addTearDown(() {
    tester.platformDispatcher.clearAllTestValues();
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(paths, null);
  });
  final Directory before = Directory.current;
  final FlutterExceptionHandler? shown = FlutterError.onError;
  final ErrorCallback? handled = PlatformDispatcher.instance.onError;
  Directory.current = folder;
  try {
    await tester.runAsync(app.main);
  } finally {
    Directory.current = before;
    FlutterError.onError = shown;
    PlatformDispatcher.instance.onError = handled;
  }
  await tester.pumpAndSettle();
}

void main() {
  late Directory folder;

  setUp(() => folder = Directory.systemTemp.createTempSync('Anna Berg '));
  tearDown(() => folder.deleteSync(recursive: true));

  for (final (
        Locale locale,
        String wrong,
        String todo,
        String copy,
        String done,
      )
      in const <(Locale, String, String, String, String)>[
        (
          Locale('de'),
          'OmniAccelerANT kann nicht starten: Ein Teil des Programms fehlt oder ist beschädigt.',
          'Installiere die App bitte noch einmal.',
          'Technische Details kopieren',
          'Kopiert',
        ),
        (
          Locale('en'),
          'OmniAccelerANT cannot start: part of the program is missing or damaged.',
          'Please install the app again.',
          'Copy technical details',
          'Copied',
        ),
      ]) {
    testWidgets('a missing library is told in "${locale.languageCode}"', (
      WidgetTester tester,
    ) async {
      final List<String> copied = watchClipboard(tester);
      await _start(tester, folder, locale);
      expect(find.text(wrong), findsOneWidget);
      expect(find.text(todo), findsOneWidget);
      await tester.tap(find.widgetWithText(FilledButton, copy));
      await tester.pump(const Duration(milliseconds: 200));
      expect(find.widgetWithText(FilledButton, done), findsOneWidget);
      expect(copied.single, contains('OmniAccelerANT 2.'));
      expect(copied.single, contains(_library));
      expect(copied.single, contains('package:omni_accelerant/'));
      await tester.pumpAndSettle(const Duration(seconds: 3));
    });
  }

  for (final String folder in const <String>[
    '/home/anna',
    '/home/anna/App (1)',
    "/home/Anna O'Neil",
    r"C:\Users\Anna O'Neil\Downloads\App (1)",
    r'\\nas\Anna (privat)\App',
  ]) {
    test('the details keep the reason, but not the folder $folder', () {
      final String at = '$folder${folder.startsWith('/') ? '/' : r'\'}';
      final String details = startFailureDetails(
        ArgumentError(
          "Failed to load dynamic library '${at}oxidant.so': ${at}onnxruntime.so.1: "
          "version `GLIBC_2.43' not found (required by ${at}oxidant.so)",
        ),
        StackTrace.empty,
      );
      expect(
        details,
        endsWith(
          "Failed to load dynamic library 'oxidant.so': onnxruntime.so.1: "
          "version `GLIBC_2.43' not found (required by oxidant.so)",
        ),
      );
    });
  }

  testWidgets('a damaged library: the details name it, but no folder', (
    WidgetTester tester,
  ) async {
    Directory('${folder.path}/third_party/OxidANT/target/release')
        .createSync(recursive: true);
    File('${folder.path}/third_party/OxidANT/target/release/$_library')
        .writeAsStringSync('cut off');
    final List<String> copied = watchClipboard(tester);
    await _start(tester, folder, const Locale('en'));
    await tester.tap(find.byType(FilledButton));
    await tester.pumpAndSettle(const Duration(seconds: 3));
    expect(copied.single, contains(_library));
    expect(copied.single, isNot(contains('Anna')));
    expect(copied.single, isNot(contains('Berg')));

    final String noted = File('${folder.path}/errors.log').readAsStringSync();
    expect(noted, contains('ArgumentError'));
    expect(noted, isNot(contains(_library)));
  });
}
