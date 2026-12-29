// What the error file keeps of an error, how much, and what a person can do with it under About me.
@TestOn('vm')
library;

import 'dart:io';
import 'dart:ui' show ErrorCallback;

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:omni_accelerant/Pages/AboutMePage/error_report.dart';
import 'package:omni_accelerant/app_target.dart';
import 'package:omni_accelerant/src/errors/error_file.dart';
import 'package:omni_accelerant/src/errors/error_file_io.dart';
import 'package:omni_accelerant/src/errors/error_file_stub.dart' as web;
import 'package:omni_accelerant/src/updates/update_check.dart';

import 'support/clipboard.dart';
import 'support/mounted_app.dart';

/// Stands for a question, an answer, a file name, a folder or a key in whatever an error quotes.
const String _marker = 'Mondscheinkuchen';

class _Quoting implements Exception {
  @override
  String toString() => 'refused: $_marker';
}

StackTrace _place(int line) =>
    StackTrace.fromString('#0      f (package:omni_accelerant/a.dart:$line:1)');

/// Runs [body] with [noteErrors] on [file], then puts the handlers back.
void _noting(ErrorFile file, void Function() body) {
  final FlutterExceptionHandler? shown = FlutterError.onError;
  final ErrorCallback? handled = PlatformDispatcher.instance.onError;
  try {
    noteErrors(file);
    body();
  } finally {
    FlutterError.onError = shown;
    PlatformDispatcher.instance.onError = handled;
  }
}

void main() {
  late Directory folder;
  late DiskErrorFile file;

  setUp(() {
    folder = Directory.systemTemp.createTempSync('omni-errors-');
    file = DiskErrorFile(folder);
  });
  tearDown(() => folder.deleteSync(recursive: true));

  String onDisk() => <String>[
    for (final FileSystemEntity entry in folder.listSync())
      (entry as File).readAsStringSync(),
  ].join();

  test('an error is noted with its time, version, system, type and place', () {
    file.add(StateError(_marker), StackTrace.current);
    final List<String> lines = file.read().split('\n');
    expect(
      lines.first,
      matches(r'^\d{4}-\d\d-\d\dT[\d:.]+Z · OmniAccelerANT [\d.]+ · \w+_\w+, '),
    );
    expect(lines.first, contains(appVersion));
    expect(lines[1], 'StateError');
    expect(lines[2], startsWith('#'));
  });

  test('nothing an error quotes reaches the disk', () {
    final FlutterExceptionHandler? shown = FlutterError.onError;
    FlutterError.onError = (_) {};
    addTearDown(() => FlutterError.onError = shown);
    const String quoting =
        '$_marker\n'
        '#0      open (file:///home/$_marker/a.dart:1:2)\n'
        '#1      $_marker is a question (package:omni_accelerant/a.dart:1:2)\n'
        '#2      f.<anonymous closure> (package:omni_accelerant/a.dart:3:4)\n'
        '#3      new G (dart:async/zone.dart:5:6)\n';
    _noting(file, () {
      for (final Object error in <Object>[
        StateError(_marker),
        _Quoting(),
        _marker,
        const FormatException(_marker, _marker),
        ArgumentError.value(_marker, _marker, _marker),
        const FileSystemException(_marker, '/home/$_marker/letter.pdf'),
        PlatformException(code: _marker, message: _marker, details: _marker),
        FlutterError(_marker),
      ]) {
        PlatformDispatcher.instance.onError!(
          error,
          StackTrace.fromString(quoting),
        );
        FlutterError.onError!(
          FlutterErrorDetails(
            exception: error,
            stack: StackTrace.fromString('$quoting#4      h (dart:ui:7:8)'),
            library: _marker,
            context: ErrorDescription(_marker),
            informationCollector: () => <DiagnosticsNode>[
              ErrorDescription(_marker),
            ],
          ),
        );
      }
    });
    expect(onDisk(), isNot(contains(_marker)));
    expect('PlatformException\n'.allMatches(onDisk()), hasLength(2));
    expect(
      onDisk(),
      contains('#2      f.<fn> (package:omni_accelerant/a.dart:3:4)'),
    );
    expect(onDisk(), contains('#3      new G (dart:async/zone.dart:5:6)'));
  });

  test('both handlers go on to the ones before them', () {
    final FlutterExceptionHandler? shown = FlutterError.onError;
    final List<Object> seen = <Object>[];
    FlutterError.onError = (FlutterErrorDetails d) => seen.add(d.exception);
    addTearDown(() => FlutterError.onError = shown);
    _noting(file, () {
      FlutterError.onError!(const FlutterErrorDetails(exception: 1));
      FlutterError.onError!(
        const FlutterErrorDetails(exception: 'silent', silent: true),
      );
      expect(
        PlatformDispatcher.instance.onError!(2.5, _place(1)),
        isFalse,
        reason: 'the engine still prints it',
      );
    });
    expect(seen, <Object>[1, 'silent']);
    expect(file.read(), allOf(contains('int'), contains('double')));
    expect(file.read(), isNot(contains('String')));
  });

  test('an error that comes back is noted once, and again after a delete', () {
    for (int i = 0; i < 100; i++) {
      file.add(StateError('$i'), _place(1));
    }
    expect('StateError'.allMatches(file.read()), hasLength(1));
    file.delete();
    expect(folder.listSync(), isEmpty);
    expect(file.read(), isEmpty);
    file.add(StateError(''), _place(1));
    expect('StateError'.allMatches(file.read()), hasLength(1));
  });

  test('the file stays under its limit, with one older copy', () {
    final DiskErrorFile small = DiskErrorFile(folder, limit: 1000);
    for (int line = 1; line <= 50; line++) {
      small.add(StateError(''), _place(line));
    }
    final List<File> kept = folder.listSync().cast<File>();
    expect(kept, hasLength(2));
    for (final File one in kept) {
      expect(one.lengthSync(), lessThanOrEqualTo(1000));
    }
    expect(small.read(), contains('a.dart:50:1'), reason: 'the newest');
    expect(small.read(), isNot(contains('a.dart:1:1')), reason: 'the oldest');
  });

  test('an endless recursion does not fill the file with one note', () {
    file.add(
      StackOverflowError(),
      StackTrace.fromString(
        <String>[
          for (int i = 0; i < 5000; i++) '#$i      f (package:a/b.dart:1:1)',
        ].join('\n'),
      ),
    );
    expect(file.read().split('\n'), hasLength(32));
  });

  test('a place that cannot be written raises no second error', () {
    final File blocked = File('${folder.path}/blocked')..createSync();
    final DiskErrorFile nowhere = DiskErrorFile(Directory(blocked.path));
    nowhere.add(StateError(''), _place(1));
    expect(nowhere.read(), isEmpty);
  });

  test('the web keeps nothing', () async {
    expect(await web.openErrorFile(), isNull);
  });

  for (final (
        Locale locale,
        String name,
        String copy,
        String delete,
        String none,
      )
      in const <(Locale, String, String, String, String)>[
        (
          Locale('de'),
          'Fehlerbericht',
          'Kopieren',
          'Löschen',
          'Bisher keine Fehler.',
        ),
        (Locale('en'), 'Error report', 'Copy', 'Delete', 'No errors so far.'),
      ]) {
    testWidgets('About me opens, copies and deletes the "$name"', (
      WidgetTester tester,
    ) async {
      _noting(file, () => file.add(StateError(''), _place(7)));
      final List<String> copied = watchClipboard(tester);
      await startApp(tester, AppTarget.desktop, at: '/aboutMe', locale: locale);
      final Finder button = find.widgetWithText(TextButton, name);
      await tester.ensureVisible(button);
      await tester.tap(button);
      await settleApp(tester, const Duration(milliseconds: 50));
      expect(find.textContaining('a.dart:7:1'), findsOneWidget);
      await tester.tap(find.widgetWithText(FilledButton, copy));
      await tester.pump(const Duration(milliseconds: 200));
      expect(copied.single, file.read());
      await tester.tap(find.widgetWithText(TextButton, delete));
      await tester.pump();
      expect(find.text(none), findsOneWidget);
      expect(folder.listSync(), isEmpty);
      expect(find.widgetWithText(FilledButton, copy), findsNothing);
      await stopApp(tester);
    });
  }

  testWidgets('a phone in German has room for the report', (
    WidgetTester tester,
  ) async {
    _noting(file, () => file.add(StateError(''), StackTrace.current));
    await startApp(
      tester,
      AppTarget.mobile,
      size: const Size(360, 640),
      at: '/aboutMe',
      locale: const Locale('de'),
    );
    final Finder button = find.byType(ErrorReportButton);
    // Clear of the bar at the bottom.
    await Scrollable.ensureVisible(tester.element(button), alignment: 0.5);
    await tester.pump();
    await tester.tap(button);
    await settleApp(tester, const Duration(milliseconds: 50));
    expect(tester.takeException(), isNull);
    expect(find.text('Löschen').hitTestable(), findsOneWidget);
    await stopApp(tester);
  });
}
