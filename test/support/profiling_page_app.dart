import 'dart:typed_data';
import 'dart:ui' show FrameTiming;

import 'package:anthology/Media/Files/file_actions.dart';
import 'package:anthology/Pages/Footer/default_footer_config.dart';
import 'package:anthology/Pages/Footer/footer.dart';
import 'package:anthology/Pages/Home/default_home_config.dart';
import 'package:anthology/app_attributes.dart';
import 'package:anthology/app_settings.dart';
import 'package:anthology/constants.dart';
import 'package:anthology/l10n/anthology_localizations.dart';
import 'package:anthology/user_settings.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:omni_accelerant/Pages/ProfilingPage/profiling_page.dart';
import 'package:omni_accelerant/Pages/omni_screen_configurations.dart';
import 'package:omni_accelerant/app_target.dart';
import 'package:omni_accelerant/l10n/app_localizations.dart';
import 'package:omni_accelerant/src/profiling/profiling_recorder.dart';
import 'package:omni_accelerant/src/rust/api/profiling.dart'
    show NodeLoad, OperatorLoad, OperatorProfile;

/// Keeps what the page offers for saving, or refuses it with [error].
class SavedFiles extends Fake implements FileActions {
  SavedFiles({this.error});

  final Object? error;
  final List<(String, String, Uint8List)> saved =
      <(String, String, Uint8List)>[];

  @override
  Future<void> saveBytes(Uint8List bytes, String filename, String mimeType) {
    if (error != null) return Future<void>.error(error!);
    saved.add((filename, mimeType, bytes));
    return Future<void>.value();
  }
}

/// A frame built in 2 ms.
FrameTiming frameTiming(int number, {required int atUs, int rasterUs = 4000}) =>
    FrameTiming(
      vsyncStart: atUs,
      buildStart: atUs,
      buildFinish: atUs + 2000,
      rasterStart: atUs + 2000,
      rasterFinish: atUs + 2000 + rasterUs,
      rasterFinishWallTime: atUs + 2000 + rasterUs,
      frameNumber: number,
    );

/// Measurements on another page: two frames, a camera frame and an answer that took the last second.
void measureAnotherPage(ProfilingRecorder recorder) {
  recorder
    ..pageVisible(visible: false)
    ..addFrames(<FrameTiming>[
      frameTiming(1, atUs: 250000),
      frameTiming(2, atUs: 500000, rasterUs: 90000),
    ])
    ..addDetection(12.5, frame: 7, fps: 29.5, detections: 2)
    ..addAnswer(
      recorder.now() - 1000000,
      timeToFirstTokenMs: 120,
      tokens: 40,
      tokensPerSecond: 20,
    );
}

/// The spans of a camera frame whose result arrived at 0, as far as the Rust core times them.
void measureTheWay(ProfilingRecorder recorder) {
  for (final (ProfileStep step, int startUs, int durationUs)
      in const <(ProfileStep, int, int)>[
        (ProfileStep.capture, -27000, 1000),
        (ProfileStep.display, -25900, 900),
        (ProfileStep.preprocess, -22000, 3000),
        (ProfileStep.model, -19000, 15000),
        (ProfileStep.postprocess, -4000, 2000),
        (ProfileStep.publish, -2000, 100),
      ]) {
    recorder.add(
      ProfileSpan(
        step,
        startUs: startUs,
        durationUs: durationUs,
        args: const <String, num>{'frame': 7},
      ),
    );
  }
}

/// The page alone over [recorder], shown while [visible] says so.
Future<void> pumpProfilingPage(
  WidgetTester tester, {
  required ProfilingRecorder recorder,
  FileActions? files,
  ValueNotifier<bool>? visible,
  Future<OperatorProfile> Function()? measureOperators,
}) async {
  tester.view.physicalSize = const Size(1280, 4000);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  final UserSettings userSettings = UserSettings(
    socialMediaLinksConfig: const {},
    businessEmail: 'test@example.com',
    myQuotation: '',
    firstName: 'Jane',
    lastName: 'Doe',
    aboutMeFileDe: 'about_de.md',
    aboutMeFileEn: 'about_en.md',
    assetPathImgOfMe: 'me.jpg',
  );
  final DefaultFooterConfig footerConfig = DefaultFooterConfig();
  final AppAttributes appAttributes = AppAttributes(
    footerConfig: footerConfig,
    homeConfig: DefaultHomeConfig(),
    appSettings: AppSettings(
      appNameDe: 'OmniAccelerANT',
      appNameEn: 'OmniAccelerANT',
      appTitleDe: 'OmniAccelerANT',
      appTitleEn: 'OmniAccelerANT',
      disableFooter: true,
    ),
    userSettings: userSettings,
    screenConfigurations: OmniScreenConfigurations(target: AppTarget.desktop),
    railAnimation: CurvedAnimation(
      parent: kAlwaysCompleteAnimation,
      curve: Curves.linear,
    ),
    showMediumSizeLayout: false,
    showLargeSizeLayout: false,
    colorSelected: ColorSeed.baseColor,
    useLightMode: true,
  );
  final Widget page = ProfilingPage(
    appAttributes: appAttributes,
    footer: Footer(
      footerPagesConfigs: const [],
      userSettings: userSettings,
      footerConfig: footerConfig,
    ),
    recorder: recorder,
    measureOperators: measureOperators,
  );
  await tester.pumpWidget(
    MaterialApp(
      localizationsDelegates: const <LocalizationsDelegate<dynamic>>[
        AnthologyLocalizations.delegate,
        ...AppLocalizations.localizationsDelegates,
      ],
      supportedLocales: AppLocalizations.supportedLocales,
      home: Scaffold(
        body: FileActionsScope(
          actions: files ?? SavedFiles(),
          child: visible == null
              ? page
              : ValueListenableBuilder<bool>(
                  valueListenable: visible,
                  builder: (context, shown, child) =>
                      TickerMode(enabled: shown, child: child!),
                  child: page,
                ),
        ),
      ),
    ),
  );
  await tester.pump();
}

/// A run of 20 ms: the first kind takes 10 ms of it, each of the others one, and what is left lies between them.
OperatorProfile operatorProfile({
  String provider = 'cpu',
  String convOn = 'CPUExecutionProvider',
  int others = 3,
}) => OperatorProfile(
  model: 'detector.onnx',
  provider: provider,
  runs: 20,
  runUs: 20000,
  operators: <OperatorLoad>[
    OperatorLoad(kind: 'Conv', provider: convOn, calls: 60, timeUs: 10000),
    for (int i = 0; i < others; i++)
      OperatorLoad(
        kind: 'Other$i',
        provider: provider == 'cpu'
            ? 'CPUExecutionProvider'
            : 'DmlExecutionProvider',
        calls: 1,
        timeUs: 500,
      ),
  ],
  slowest: const <NodeLoad>[
    NodeLoad(name: '/stem/Conv', kind: 'Conv', timeUs: 1000),
  ],
);
