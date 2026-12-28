import 'dart:async';
import 'dart:convert';

import 'package:anthology/app_shell.dart';
import 'package:anthology/constants.dart';
import 'package:material_ui/material_ui.dart';

import 'package:omni_accelerant/src/camera_view/detection_settings.dart';
import 'package:omni_accelerant/src/storage/text_store.dart';

/// The store name: `app_settings.json` natively, `omni_accelerant.app_settings` on the web.
const String savedSettingsName = 'app_settings';

/// One camera's threshold and classes, as saved.
@immutable
class SavedDetection {
  const SavedDetection({required this.threshold, required this.classes});

  SavedDetection.of(DetectionSettings settings)
    : threshold = settings.scoreThreshold,
      classes = settings.classes;

  /// `null` for anything but `{threshold: number, classes: [int…]}`, so a damaged entry keeps the defaults.
  static SavedDetection? fromJson(Object? json) => switch (json) {
    {'threshold': final num threshold, 'classes': final List<Object?> classes}
        when classes.every((c) => c is int) =>
      SavedDetection(
        threshold: threshold.toDouble(),
        classes: List<int>.unmodifiable(classes.cast<int>()),
      ),
    _ => null,
  };

  final double threshold;
  final List<int> classes;

  Map<String, Object?> toJson() => <String, Object?>{
    'threshold': threshold,
    'classes': classes,
  };
}

/// What the app keeps between runs: its appearance, its language and both cameras' detection settings. One model,
/// one store; a field never saved stays `null` and the app's default holds.
@immutable
class SavedSettings {
  const SavedSettings({
    this.lightMode,
    this.colorSeed,
    this.languageCode,
    this.webcam,
    this.browserCamera,
    this.device,
    this.checkForVersions,
  });

  /// Reads what [toJson] wrote; a missing or mistyped field is left out rather than refusing the rest.
  factory SavedSettings.fromJson(Map<String, Object?> json) => SavedSettings(
    lightMode: json['lightMode'] is bool ? json['lightMode']! as bool : null,
    colorSeed: switch (json['colorSeed']) {
      final int seed when seed >= 0 && seed < ColorSeed.values.length => seed,
      _ => null,
    },
    languageCode: json['language'] is String
        ? json['language']! as String
        : null,
    webcam: SavedDetection.fromJson(json['webcam']),
    browserCamera: SavedDetection.fromJson(json['browserCamera']),
    device: switch (json['device']) {
      final String device when device.isNotEmpty => device,
      _ => null,
    },
    checkForVersions: switch (json['checkForVersions']) {
      final bool check => check,
      _ => null,
    },
  );

  final bool? lightMode;

  /// An index into [ColorSeed.values].
  final int? colorSeed;
  final String? languageCode;

  /// The native webcam's settings, which the agent's acts share.
  final SavedDetection? webcam;

  /// The web build's camera on the Stream page.
  final SavedDetection? browserCamera;

  /// What the native detector runs on, for the camera and for pictures; an `inferenceDevices` name or `auto`.
  final String? device;

  /// Whether the About page may ask GitHub for a newer version.
  final bool? checkForVersions;

  ThemeMode? get themeMode => switch (lightMode) {
    true => ThemeMode.light,
    false => ThemeMode.dark,
    null => null,
  };

  SavedSettings copyWith({
    bool? lightMode,
    int? colorSeed,
    String? languageCode,
    SavedDetection? webcam,
    SavedDetection? browserCamera,
    String? device,
    bool? checkForVersions,
  }) => SavedSettings(
    lightMode: lightMode ?? this.lightMode,
    colorSeed: colorSeed ?? this.colorSeed,
    languageCode: languageCode ?? this.languageCode,
    webcam: webcam ?? this.webcam,
    browserCamera: browserCamera ?? this.browserCamera,
    device: device ?? this.device,
    checkForVersions: checkForVersions ?? this.checkForVersions,
  );

  Map<String, Object?> toJson() => <String, Object?>{
    'lightMode': ?lightMode,
    'colorSeed': ?colorSeed,
    'language': ?languageCode,
    'webcam': ?webcam?.toJson(),
    'browserCamera': ?browserCamera?.toJson(),
    'device': ?device,
    'checkForVersions': ?checkForVersions,
  };
}

/// What [store] keeps, with both cameras following it; `main` calls it before the first frame.
Future<SavedSettingsController> restoreSettings(
  TextStore store, {
  required DetectionSettings webcam,
  required DetectionSettings browserCamera,
  ValueNotifier<String>? device,
}) async {
  final controller = await SavedSettingsController.load(store)
    ..follow(webcam, browser: false)
    ..follow(browserCamera, browser: true);
  if (device != null) controller.followDevice(device);
  return controller;
}

/// Keeps [settings] in its store: every change is written, one write after the other.
class SavedSettingsController {
  SavedSettingsController(this.store, [this.settings = const SavedSettings()]);

  /// What the store holds; nothing, or something unreadable, starts from the defaults.
  static Future<SavedSettingsController> load(TextStore store) async {
    try {
      final text = await store.read();
      final json = text == null ? null : jsonDecode(text);
      return SavedSettingsController(
        store,
        json is Map<String, Object?>
            ? SavedSettings.fromJson(json)
            : const SavedSettings(),
      );
    } on Object catch (error) {
      debugPrint(
        'saved settings unreadable, starting from the defaults: $error',
      );
      return SavedSettingsController(store);
    }
  }

  final TextStore store;
  SavedSettings settings;
  Future<void> _writing = Future<void>.value();

  /// Done once every change so far is written; tests wait on it.
  Future<void> get saved => _writing;

  void update(SavedSettings Function(SavedSettings settings) change) {
    settings = change(settings);
    final text = jsonEncode(settings.toJson());
    _writing = _writing
        .then((_) => store.write(text))
        .catchError(
          (Object error) => debugPrint('settings could not be saved: $error'),
        );
  }

  /// Gives [detection] the saved values, then saves each change of it under [browser]'s or the webcam's entry.
  void follow(DetectionSettings detection, {required bool browser}) {
    final saved = browser ? settings.browserCamera : settings.webcam;
    if (saved != null) {
      detection.remember(
        scoreThreshold: saved.threshold,
        classes: saved.classes,
      );
    }
    detection.addListener(
      () => update(
        (s) => browser
            ? s.copyWith(browserCamera: SavedDetection.of(detection))
            : s.copyWith(webcam: SavedDetection.of(detection)),
      ),
    );
  }

  /// Gives [device] the saved choice, then saves each change of it.
  void followDevice(ValueNotifier<String> device) {
    device
      ..value = settings.device ?? device.value
      ..addListener(() => update((s) => s.copyWith(device: device.value)));
  }

  /// Gives [enabled] the saved switch, then saves each change until the returned callback is called.
  VoidCallback followUpdateCheck(ValueNotifier<bool> enabled) {
    void changed() =>
        update((s) => s.copyWith(checkForVersions: enabled.value));
    enabled
      ..value = settings.checkForVersions ?? enabled.value
      ..addListener(changed);
    return () => enabled.removeListener(changed);
  }

  /// [runtime] with handlers that save the brightness, colour and language before the shell applies them.
  KataglyphisAppShellRuntime saving(
    KataglyphisAppShellRuntime runtime,
    List<String> supportedLocales,
  ) => KataglyphisAppShellRuntime(
    railAnimation: runtime.railAnimation,
    showMediumSizeLayout: runtime.showMediumSizeLayout,
    showLargeSizeLayout: runtime.showLargeSizeLayout,
    currentLanguageIndex: runtime.currentLanguageIndex,
    useLightMode: runtime.useLightMode,
    colorSelected: runtime.colorSelected,
    handleBrightnessChange: (bool light) {
      update((s) => s.copyWith(lightMode: light));
      runtime.handleBrightnessChange(light);
    },
    handleColorSelect: (int seed) {
      update((s) => s.copyWith(colorSeed: seed));
      runtime.handleColorSelect(seed);
    },
    handleLanguageSelect: (int index) {
      if (index >= 0 && index < supportedLocales.length) {
        update((s) => s.copyWith(languageCode: supportedLocales[index]));
      }
      runtime.handleLanguageSelect(index);
    },
  );
}
