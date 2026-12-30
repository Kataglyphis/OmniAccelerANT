// Use of this source code is governed by a BSD-style license that can be
// found in the LICENSE file.

import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';

import 'package:anthology/Licenses/bundled_licenses.dart';
import 'package:anthology/Pages/Footer/default_footer_config.dart';
import 'package:anthology/Pages/Home/default_home_config.dart';
import 'package:anthology/Theme/kataglyphis_theme.dart';
import 'package:anthology/Widgets/CommandPalette/command_palette.dart';
import 'package:anthology/Widgets/CommandPalette/shared_commands.dart';
import 'package:anthology/app_settings.dart';
import 'package:anthology/app_shell.dart';
import 'package:anthology/constants.dart';
import 'package:anthology/kataglyphis_profile.dart';
import 'package:anthology/settings_loader.dart';
import 'package:anthology/user_settings.dart';

import 'package:omni_accelerant/CommandPalette/app_commands.dart';
import 'package:omni_accelerant/Pages/AiPlaygroundPage/ai_page_frame.dart'
    show filesModeAvailableFor;
import 'package:omni_accelerant/Pages/StreamPage/browser_camera_section.dart';
import 'package:omni_accelerant/Pages/StreamPage/webcam_control.dart';
import 'package:omni_accelerant/Pages/omni_screen_configurations.dart';
import 'package:omni_accelerant/Routing/omni_router.dart';
import 'package:omni_accelerant/l10n/app_localizations.dart';
import 'package:omni_accelerant/settings/saved_settings.dart';
import 'package:omni_accelerant/settings/webrtc_settings.dart';
import 'package:omni_accelerant/src/boot/rust_core.dart';
import 'package:omni_accelerant/src/boot/agent_self_check.dart';
import 'package:omni_accelerant/src/boot/onnx_self_check.dart';
import 'package:omni_accelerant/src/boot/start_failure.dart';
import 'package:omni_accelerant/src/boot/text_self_check.dart';
import 'package:omni_accelerant/src/boot/url_options.dart';
import 'package:omni_accelerant/src/boot/webcam_self_check.dart';
import 'package:omni_accelerant/src/boot/self_check_exit_stub.dart'
    if (dart.library.io) 'package:omni_accelerant/src/boot/self_check_exit_io.dart';
import 'package:omni_accelerant/src/boot/whole_libraries_stub.dart'
    if (dart.library.io) 'package:omni_accelerant/src/boot/whole_libraries_io.dart';
import 'package:omni_accelerant/src/errors/error_file.dart';
import 'package:omni_accelerant/src/inference/apk_detector.dart';
import 'package:omni_accelerant/src/knowledge/knowledge_boot.dart';
import 'package:omni_accelerant/src/knowledge/knowledge_controller.dart';
import 'package:omni_accelerant/src/rust/api/onnx.dart' show checkOrtDevice;
import 'package:omni_accelerant/src/rust/frb_generated.dart';
import 'package:omni_accelerant/src/storage/text_store.dart';
import 'package:omni_accelerant/src/updates/update_check.dart';
import 'package:omni_accelerant/third_party_licenses.dart';
import 'package:omni_accelerant/app_target.dart';

/// Everything read off disk before the first frame.
typedef OmniBootstrapData = (AppSettings, UserSettings, WebRTCSettings);

/// Loads the app's settings, the owner's profile and the live camera's settings, in parallel.
Future<OmniBootstrapData> loadAppSettings() async {
  final SettingsLoader loader = SettingsLoader();
  final Future<AppSettings> app = loader.load(
    appSettingsPath,
    parseAppSettings,
  );
  final Future<UserSettings> profile = loader.load(
    profilePath,
    parseKataglyphisProfile,
  );
  final Future<WebRTCSettings> webrtc = loader.load(
    'assets/settings/webrtc_settings.json',
    (json) => WebRTCSettings.fromJsonFile(json as Map<String, dynamic>),
  );
  // Rethrows the first failure as it was thrown; the record's own `wait` would wrap it, and the shell shows it.
  await Future.wait<Object?>(<Future<Object?>>[app, profile, webrtc]);
  return (await app, await profile, await webrtc);
}

/// The settings, once the core has taken the device it was started with; the shell shows a refusal in the app's place.
Future<OmniBootstrapData> loadBootData() async {
  if (rustCoreAvailable) checkOrtDevice();
  return loadAppSettings();
}

Future<void> main([List<String> args = const <String>[]]) async {
  if (!kIsWeb && args.isNotEmpty && args.first == '--onnx-profile-image') {
    try {
      if (args.length != 5) {
        throw ArgumentError(
          'Expected image, two output paths and a profile prefix.',
        );
      }
      await RustLib.init().timeout(const Duration(seconds: 20));
      runProfiledDetector(args);
      finishSelfCheck('ONNX detector profile completed.', 0);
    } catch (error) {
      finishSelfCheck('ONNX detector profile failed: $error', 1);
    }
  }
  if (!kIsWeb && args.length == 2 && args.first == '--detect-check') {
    try {
      WidgetsFlutterBinding.ensureInitialized();
      await RustLib.init().timeout(const Duration(seconds: 20));
      await requireApkDetector();
      final int cats = await runDetectCheck(await readSelfCheckFile(args[1]));
      finishSelfCheck(
        'Detect check: $cats cat(s) at score $detectCheckScore or more, '
        'at least $detectCheckMinimum required.',
        cats >= detectCheckMinimum ? 0 : 1,
      );
    } catch (error) {
      finishSelfCheck('Detect check failed: $error', 1);
    }
  }
  if (!kIsWeb && args.length == 3 && args.first == '--detect-latency') {
    try {
      WidgetsFlutterBinding.ensureInitialized();
      await RustLib.init().timeout(const Duration(seconds: 20));
      finishSelfCheck(
        await runDetectLatency(
          await readSelfCheckFile(args[1]),
          int.parse(args[2]),
        ),
        0,
      );
    } catch (error) {
      finishSelfCheck('Detect latency failed: $error', 1);
    }
  }
  if (!kIsWeb && args.length == 1 && args.single == '--onnx-check') {
    try {
      await RustLib.init().timeout(const Duration(seconds: 20));
      final int count = runOnnxSelfCheck();
      finishSelfCheck(
        'ONNX model inference succeeded ($count detections); GPU placement was not checked.',
        0,
      );
    } catch (error) {
      finishSelfCheck('ONNX model inference failed: $error', 1);
    }
  }
  if (!kIsWeb &&
      (args.length == 2 || args.length == 4) &&
      args.first == '--text-check') {
    final (String message, int code) = await textCheckCommand(
      args,
      init: () => RustLib.init().timeout(const Duration(seconds: 20)),
      writeReport: writeSelfCheckReport,
    );
    finishSelfCheck(message, code);
  }
  if (!kIsWeb && args.length == 4 && args.first == '--agent-check') {
    final (String message, int code) = await agentCheckCommand(
      args,
      init: () => RustLib.init().timeout(const Duration(seconds: 20)),
      writeReport: writeSelfCheckReport,
    );
    finishSelfCheck(message, code);
  }
  if (!kIsWeb && args.length == 2 && args.first == '--webcam-check') {
    WidgetsFlutterBinding.ensureInitialized();
    final (String message, int code) = await webcamCheckCommand(
      args[1],
      init: () => RustLib.init().timeout(const Duration(seconds: 20)),
      writeReport: writeSelfCheckReport,
    );
    finishSelfCheck(message, code);
  }
  WidgetsFlutterBinding.ensureInitialized();
  final ErrorFile? errors = await openErrorFile();
  if (errors != null) noteErrors(errors);
  try {
    requireWholeLibraries();
    // The timeout matters: without web/pkg/ frb's loader never completes, and the page would stay on its spinner.
    await loadRustCore(
      () => RustLib.init().timeout(const Duration(seconds: 20)),
      // Firefox and Safari refuse the core's shared wasm memory without COOP/COEP, and the web streams without it.
      optional: kIsWeb,
    );
  } on Object catch (error, stack) {
    errors?.add(error, stack);
    runApp(StartFailure(details: startFailureDetails(error, stack)));
    return;
  }
  // Before the first frame, so the saved theme and language are the first ones drawn.
  final SavedSettingsController saved = await restoreSettings(
    appTextStore(savedSettingsName),
    webcam: WebcamControl.instance,
    browserCamera: browserDetectionSettings,
    device: WebcamControl.instance.chosenDevice,
  );
  registerFallbackFontLicenses();
  registerThirdPartyLicenses();
  runApp(App(saved: saved));
  if (filesModeAvailableFor(currentAppTarget)) {
    keepReading(KnowledgeController.instance);
  }
}

/// OmniAccelerANT's binding of the shared [KataglyphisAppShell].
class App extends StatefulWidget {
  const App({super.key, this.saved, this.target, this.updateCheck});

  /// The settings kept between runs; tests start without, from the defaults, and save nothing.
  final SavedSettingsController? saved;

  /// The pages' target; tests set it, a build is [currentAppTarget].
  final AppTarget? target;

  /// The update checker; tests inject a fake fetcher through it.
  final UpdateCheck? updateCheck;

  @override
  State<App> createState() => _AppState();
}

class _AppState extends State<App> {
  VoidCallback? _stopFollowingUpdateCheck;

  UpdateCheck get _check => widget.updateCheck ?? UpdateCheck.instance;

  @override
  void initState() {
    super.initState();
    _followUpdateCheck();
  }

  @override
  void didUpdateWidget(covariant App oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (!identical(oldWidget.saved, widget.saved) ||
        !identical(oldWidget.updateCheck, widget.updateCheck)) {
      _followUpdateCheck();
    }
  }

  void _followUpdateCheck() {
    _stopFollowingUpdateCheck?.call();
    _stopFollowingUpdateCheck = widget.saved?.followUpdateCheck(_check.enabled);
  }

  @override
  void dispose() {
    _stopFollowingUpdateCheck?.call();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final SavedSettingsController? saved = widget.saved;
    final AppTarget? target = widget.target;
    final UpdateCheck check = _check;
    final SavedSettings? kept = saved?.settings;
    final int? seed = kept?.colorSeed;
    return KataglyphisAppShell<OmniBootstrapData>(
      // Only a replaced checker rebuilds the shell; theme, language and layout changes retain its router.
      key: ValueKey<UpdateCheck>(check),
      loadBootstrapData: loadBootData,
      themeBuilder: kataglyphisTheme,
      overlayBuilder: (context, child, router) => CommandPalette(
        commands: (context) => appCommands(context, router),
        texts: sharedPaletteTexts,
        child: child,
      ),
      // Until a visitor picks one, their browser's or system's colour scheme, as on the docs sites.
      initialThemeMode: kept?.themeMode ?? ThemeMode.system,
      initialColorSeed: seed == null
          ? ColorSeed.baseColor
          : ColorSeed.values[seed],
      // Uri.base is the page's address on the web; a native app's has no query, so its saved language comes first.
      initialLocale: startLocale(Uri.base, kept?.languageCode),
      // Then the OS's languages natively and the browser's on the web; otherwise the first in the settings.
      preferredLocales: WidgetsBinding.instance.platformDispatcher.locales,
      appLocalizationsDelegates: const <LocalizationsDelegate<dynamic>>[
        AppLocalizations.delegate,
      ],
      buildBinding: (OmniBootstrapData data, KataglyphisAppShellRuntime shell) {
        final (appSettings, userSettings, webrtcSettings) = data;
        // Each brightness, colour and language change is saved before the shell applies it.
        final KataglyphisAppShellRuntime runtime =
            saved?.saving(shell, appSettings.supportedLocales ?? const []) ??
            shell;

        return KataglyphisAppShellBinding(
          appAttributes: runtime.buildAppAttributes(
            footerConfig: DefaultFooterConfig(),
            homeConfig: DefaultHomeConfig(),
            appSettings: appSettings,
            userSettings: userSettings,
            screenConfigurations: OmniScreenConfigurations(
              target: target ?? currentAppTarget,
            ),
          ),
          routesCreator: OmniRoutes(
            webrtcSettings: webrtcSettings,
            updateCheck: check,
          ),
        );
      },
    );
  }
}
