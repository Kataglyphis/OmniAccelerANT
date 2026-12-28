@TestOn('vm')
library;

import 'dart:convert';
import 'dart:io';

import 'package:anthology/Testing/real_fonts.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'package:omni_accelerant/main.dart';
import 'package:omni_accelerant/settings/saved_settings.dart';
import 'package:omni_accelerant/src/camera_view/detection_settings.dart';
import 'package:omni_accelerant/src/storage/text_store.dart';
import 'package:omni_accelerant/src/storage/text_store_io.dart';

import 'support/fake_update_check.dart';

/// A store whose writes always fail, as a read-only disk's would.
class _ReadOnly extends FileTextStore {
  _ReadOnly(Directory dir) : super(() async => dir, 'app_settings.json');

  @override
  Future<void> write(String text) async =>
      throw const FileSystemException('read-only');
}

/// A store without a disk: a widget test's fake clock cannot wait for one.
class _Memory implements TextStore {
  String? _text;

  @override
  Future<String?> read() async => _text;

  @override
  Future<void> write(String text) async => _text = text;
}

// The settings and the fonts load off the fake clock; real time lets them finish.
Future<void> _settle(WidgetTester tester) async {
  for (int i = 0; i < 40; i++) {
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 10)),
    );
    await tester.pump(const Duration(milliseconds: 50));
  }
}

MaterialApp _materialApp(WidgetTester tester) =>
    tester.widget<MaterialApp>(find.byType(MaterialApp));

void main() {
  late Directory dir;
  late FileTextStore store;
  setUp(() {
    dir = Directory.systemTemp.createTempSync('saved-settings-');
    store = FileTextStore(() async => dir, '$savedSettingsName.json');
  });
  tearDown(() => dir.deleteSync(recursive: true));

  test('the model writes only what was set and reads it back', () {
    const SavedSettings settings = SavedSettings(
      lightMode: true,
      colorSeed: 2,
      languageCode: 'de',
      webcam: SavedDetection(threshold: 0.5, classes: <int>[0, 15]),
      checkForVersions: false,
    );
    final Map<String, Object?> json = settings.toJson();
    expect(json.keys, <String>[
      'lightMode',
      'colorSeed',
      'language',
      'webcam',
      'checkForVersions',
    ]);
    final SavedSettings back = SavedSettings.fromJson(
      jsonDecode(jsonEncode(json)) as Map<String, Object?>,
    );
    expect(back.themeMode, ThemeMode.light);
    expect((back.colorSeed, back.languageCode), (2, 'de'));
    expect(back.webcam!.classes, <int>[0, 15]);
    expect(back.browserCamera, isNull);
    expect(back.checkForVersions, isFalse);
    expect(const SavedSettings().themeMode, isNull);
  });

  test('a damaged field keeps its default and spares the rest', () {
    final SavedSettings settings = SavedSettings.fromJson(<String, Object?>{
      'lightMode': 'yes',
      'colorSeed': 999,
      'language': 'en',
      'webcam': <String, Object?>{
        'threshold': 0.3,
        'classes': <Object?>['x'],
      },
      'checkForVersions': 'yes',
    });
    expect(settings.lightMode, isNull);
    expect(settings.colorSeed, isNull);
    expect(settings.languageCode, 'en');
    expect(settings.webcam, isNull);
    expect(settings.checkForVersions, isNull);
    expect(
      SavedSettings.fromJson(<String, Object?>{}).checkForVersions,
      isNull,
    );
  });

  test('the chosen device survives a restart', () async {
    final first = await SavedSettingsController.load(store);
    final chosen = ValueNotifier<String>('auto');
    first.followDevice(chosen);
    expect(chosen.value, 'auto');
    chosen.value = 'directml:1';
    await first.saved;

    final second = await SavedSettingsController.load(store);
    final restored = ValueNotifier<String>('auto');
    second.followDevice(restored);
    expect(restored.value, 'directml:1');
    expect(
      SavedSettings.fromJson(<String, Object?>{'device': 3}).device,
      isNull,
    );
  });

  test(
    'nothing saved, or an unreadable file, starts from the defaults',
    () async {
      expect(
        (await SavedSettingsController.load(store)).settings.lightMode,
        isNull,
      );
      File('${dir.path}/$savedSettingsName.json').writeAsStringSync('[1');
      expect(
        (await SavedSettingsController.load(store)).settings.toJson(),
        isEmpty,
      );
    },
  );

  test('a camera\'s threshold and classes survive a restart', () async {
    final SavedSettingsController first = await SavedSettingsController.load(
      store,
    );
    final DetectionSettings camera = DetectionSettings(scoreThreshold: 0.25);
    first.follow(camera, browser: true);
    camera.remember(scoreThreshold: 0.6, classes: <int>[15]);
    await first.saved;

    final SavedSettingsController second = await SavedSettingsController.load(
      store,
    );
    final DetectionSettings again = DetectionSettings(scoreThreshold: 0.25);
    second.follow(again, browser: true);
    expect(again.scoreThreshold, 0.6);
    expect(again.classes, <int>[15]);
    final DetectionSettings webcam = DetectionSettings(scoreThreshold: 0.25);
    second.follow(webcam, browser: false);
    expect(webcam.scoreThreshold, 0.25, reason: 'the webcam has its own entry');
  });

  test('restoring gives each camera its own saved entry', () async {
    await store.write(
      jsonEncode(<String, Object?>{
        'webcam': <String, Object?>{
          'threshold': 0.3,
          'classes': <int>[0],
        },
        'browserCamera': <String, Object?>{
          'threshold': 0.7,
          'classes': <int>[],
        },
      }),
    );
    final DetectionSettings webcam = DetectionSettings(scoreThreshold: 0.25);
    final DetectionSettings browser = DetectionSettings(scoreThreshold: 0.25);
    final SavedSettingsController saved = await restoreSettings(
      store,
      webcam: webcam,
      browserCamera: browser,
    );
    expect((webcam.scoreThreshold, browser.scoreThreshold), (0.3, 0.7));
    webcam.setClasses(<int>[15]);
    await saved.saved;
    expect(saved.settings.webcam!.classes, <int>[15]);
    expect(saved.settings.browserCamera!.threshold, 0.7);
  });

  test('a store that cannot write keeps the settings in memory', () async {
    final SavedSettingsController saved = SavedSettingsController(
      _ReadOnly(dir),
    );
    saved.update((SavedSettings s) => s.copyWith(lightMode: true));
    await saved.saved;
    expect(saved.settings.lightMode, isTrue);
  });

  testWidgets('theme and language survive a restart (TP-W9.6)', (
    WidgetTester tester,
  ) async {
    await tester.runAsync(loadAnthologyFonts);
    tester.view.physicalSize = const Size(360, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    tester.platformDispatcher.platformBrightnessTestValue = Brightness.dark;
    addTearDown(tester.platformDispatcher.clearPlatformBrightnessTestValue);

    final TextStore memory = _Memory();
    final SavedSettingsController first = await SavedSettingsController.load(
      memory,
    );
    await tester.pumpWidget(App(saved: first, updateCheck: fakeUpdateCheck()));
    await _settle(tester);
    expect(_materialApp(tester).themeMode, ThemeMode.system);
    final MaterialApp before = _materialApp(tester);
    final Locale other = before.supportedLocales.firstWhere(
      (Locale l) => l.languageCode != before.locale!.languageCode,
    );

    await tester.tap(
      find.byIcon(Icons.light_mode_outlined).hitTestable().first,
    );
    await _settle(tester);
    await tester.tap(find.byIcon(Icons.translate).hitTestable().first);
    await _settle(tester);
    await tester.tap(
      find.text(other.languageCode.toUpperCase()).hitTestable().last,
    );
    await _settle(tester);
    expect(_materialApp(tester).themeMode, ThemeMode.light);
    expect(_materialApp(tester).locale, other);

    // A restart: a new widget tree from what the store holds.
    await tester.pumpWidget(const SizedBox());
    final SavedSettingsController second = await SavedSettingsController.load(
      memory,
    );
    await tester.pumpWidget(
      App(key: UniqueKey(), saved: second, updateCheck: fakeUpdateCheck()),
    );
    await _settle(tester);
    expect(_materialApp(tester).themeMode, ThemeMode.light);
    expect(_materialApp(tester).locale, other);
    await tester.pumpWidget(const SizedBox());
    await _settle(tester);
  });
}
