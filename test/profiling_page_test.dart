@TestOn('vm')
library;

import 'dart:convert';
import 'dart:typed_data';
import 'dart:ui' show FrameTiming, PointerDeviceKind;

import 'package:anthology/Media/Files/file_actions.dart';
import 'package:anthology/Pages/Footer/default_footer_config.dart';
import 'package:anthology/Pages/Footer/footer.dart';
import 'package:anthology/Pages/Home/default_home_config.dart';
import 'package:anthology/app_attributes.dart';
import 'package:anthology/app_settings.dart';
import 'package:anthology/constants.dart';
import 'package:anthology/user_settings.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:omni_accelerant/Pages/ProfilingPage/profiling_chart.dart';
import 'package:omni_accelerant/Pages/ProfilingPage/profiling_page.dart';
import 'package:omni_accelerant/Pages/ProfilingPage/value_bars.dart';
import 'package:omni_accelerant/Pages/omni_screen_configurations.dart';
import 'package:omni_accelerant/app_target.dart';
import 'package:omni_accelerant/l10n/app_localizations.dart';
import 'package:omni_accelerant/src/profiling/profiling_recorder.dart';
import 'package:omni_accelerant/src/profiling/profiling_stats.dart';
import 'package:omni_accelerant/src/profiling/trace_export.dart';

/// Keeps what the page offers for saving, or refuses it with [error].
class _Files extends Fake implements FileActions {
  _Files({this.error});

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

/// One second of measurements: two frames, a camera frame and an answer.
void _measure(ProfilingRecorder recorder) {
  recorder
    ..addFrames(<FrameTiming>[
      for (int i = 1; i <= 2; i++)
        FrameTiming(
          vsyncStart: i * 1000,
          buildStart: i * 1000,
          buildFinish: i * 1000 + 2000,
          rasterStart: i * 1000 + 2000,
          rasterFinish: i * 1000 + (i == 2 ? 92000 : 6000),
          rasterFinishWallTime: i * 1000 + 6000,
          frameNumber: i,
        ),
    ])
    ..addDetection(12.5, frame: 7, fps: 29.5, detections: 2)
    ..addAnswer(
      -1999000,
      timeToFirstTokenMs: 120,
      tokens: 40,
      tokensPerSecond: 20,
    );
}

/// The page alone over [recorder], shown while [visible] says so.
Future<void> _pump(
  WidgetTester tester, {
  required ProfilingRecorder recorder,
  FileActions? files,
  ValueNotifier<bool>? visible,
}) async {
  tester.view.physicalSize = const Size(1280, 2400);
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
    screenConfigurations: OmniScreenConfigurations(
      blogPageConfigs: const [],
      target: AppTarget.desktop,
    ),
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
  );
  await tester.pumpWidget(
    MaterialApp(
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      home: Scaffold(
        body: FileActionsScope(
          actions: files ?? _Files(),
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

/// The text of the pointer's readout on the chart, such as `Interface: build a frame: 2.0 ms`.
Finder _readout(String series) => find.textContaining('$series: ');

void main() {
  testWidgets('record, measure, stop and export', (WidgetTester tester) async {
    int clock = 0;
    final ProfilingRecorder recorder = ProfilingRecorder(now: () => clock);
    addTearDown(recorder.stop);
    final _Files files = _Files();
    await _pump(tester, recorder: recorder, files: files);
    expect(find.text('Nothing recorded yet.'), findsOneWidget);
    expect(
      tester.widget<OutlinedButton>(find.byType(OutlinedButton)).onPressed,
      isNull,
    );

    await tester.tap(find.text('Record'));
    await tester.pump();
    expect(recorder.recording, isTrue);
    expect(find.text('Recording, 0 s'), findsOneWidget);

    _measure(recorder);
    clock = 2000000;
    await tester.pump(const Duration(milliseconds: 500));
    expect(find.text('Recording, 2 s'), findsOneWidget);
    expect(find.text('Frames drawn'), findsOneWidget);
    expect(find.text('1 (50.0 %)'), findsOneWidget, reason: 'the 86 ms raster');
    expect(find.text('29.5'), findsOneWidget);
    expect(find.text('120.0 ms'), findsOneWidget);
    expect(find.text('20.0'), findsOneWidget);
    expect(find.text('Time per step'), findsOneWidget);
    expect(find.text('Language model: whole answer'), findsOneWidget);
    expect(find.text('2.0 s'), findsWidgets, reason: 'the answer took 2 s');
    expect(find.byType(ProfilingChart), findsNWidgets(2));

    await tester.tap(find.text('Stop'));
    await tester.pump();
    expect(recorder.recording, isFalse);
    expect(find.text('Recorded 2 s'), findsOneWidget);
    await tester.pump(const Duration(seconds: 2));

    await tester.tap(find.text('Export trace'));
    await tester.pump();
    final (String name, String type, Uint8List bytes) = files.saved.single;
    expect(name, matches(r'^omni-profile-\d{4}-\d\d-\d\dT[\d-]+\.json$'));
    expect(type, 'application/json');
    expect(
      (jsonDecode(utf8.decode(bytes)) as Map)['otherData'],
      <String, dynamic>{'producer': profilingMarker},
    );
  });

  testWidgets('a failed export says why', (WidgetTester tester) async {
    final ProfilingRecorder recorder = ProfilingRecorder(now: () => 0)..start();
    addTearDown(recorder.stop);
    _measure(recorder);
    await _pump(
      tester,
      recorder: recorder,
      files: _Files(error: StateError('disk full')),
    );
    await tester.tap(find.text('Export trace'));
    await tester.pump();
    expect(
      find.text('The trace could not be saved: Bad state: disk full'),
      findsOneWidget,
    );
  });

  testWidgets('an off-screen page does not rebuild over its measurement', (
    WidgetTester tester,
  ) async {
    final ValueNotifier<bool> visible = ValueNotifier<bool>(false);
    addTearDown(visible.dispose);
    final ProfilingRecorder recorder = ProfilingRecorder(now: () => 0)..start();
    addTearDown(recorder.stop);
    await _pump(tester, recorder: recorder, visible: visible);
    expect(find.text('Stop'), findsOneWidget, reason: 'it resumes following');

    _measure(recorder);
    await tester.pump(const Duration(seconds: 1));
    expect(find.text('Nothing recorded yet.'), findsOneWidget);

    visible.value = true;
    await tester.pump();
    expect(find.text('Time per step'), findsOneWidget);
  });

  testWidgets('the pointer reads a point of a chart', (
    WidgetTester tester,
  ) async {
    final ProfilingRecorder recorder = ProfilingRecorder(now: () => 0)..start();
    addTearDown(recorder.stop);
    _measure(recorder);
    await _pump(tester, recorder: recorder);
    expect(_readout('Interface: build a frame'), findsNothing);

    final Finder chart = find.byType(ProfilingChart).first;
    final Finder plot = find.descendant(
      of: chart,
      matching: find.byType(CustomPaint),
    );
    final TestGesture mouse = await tester.createGesture(
      kind: PointerDeviceKind.mouse,
    );
    addTearDown(mouse.removePointer);
    await mouse.addPointer(location: Offset.zero);
    await mouse.moveTo(tester.getTopRight(plot.last) + const Offset(-1, 20));
    await tester.pump();
    expect(find.text('Interface: draw a frame: 90.0 ms'), findsOneWidget);
    expect(_readout('Interface: build a frame'), findsOneWidget);

    await mouse.moveTo(Offset.zero);
    await tester.pump();
    expect(_readout('Interface: build a frame'), findsNothing);
  });

  testWidgets('the core\'s spans show a camera frame\'s way to the app', (
    WidgetTester tester,
  ) async {
    final ProfilingRecorder recorder = ProfilingRecorder(now: () => 0)..start();
    addTearDown(recorder.stop);
    _measure(recorder);
    await _pump(tester, recorder: recorder);
    expect(find.byType(ValueBars), findsNothing);

    // The frame whose result arrived at 0.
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
    await tester.pump(const Duration(milliseconds: 500));
    expect(find.text('Camera to app, median'), findsOneWidget);
    expect(find.text('27.0 ms'), findsOneWidget);
    expect(find.textContaining('Median over one frame.'), findsOneWidget);
    expect(find.text('100 µs'), findsWidgets, reason: 'the hand-over');

    final Finder bars = find.descendant(
      of: find.byType(ValueBars),
      matching: find.byType(Container),
    );
    expect(bars, findsNWidgets(CameraPart.values.length));
    final Finder model = bars.at(CameraPart.model.index);
    expect(
      tester.getSize(model).width /
          tester.getSize(bars.at(CameraPart.waiting.index)).width,
      moreOrLessEquals(5),
      reason: '15 ms against 3 ms',
    );
    expect(
      find.byTooltip(
        '90th percentile: 15.0 ms\n99th percentile: 15.0 ms\nLongest: 15.0 ms',
      ),
      findsOneWidget,
    );

    final Finder name = find.text('Run the model');
    expect(
      tester.getTopRight(name).dx,
      lessThanOrEqualTo(tester.getTopLeft(model).dx),
    );
    tester.view.physicalSize = const Size(420, 4000);
    await tester.pump();
    expect(
      tester.getBottomLeft(name).dy,
      lessThanOrEqualTo(tester.getTopLeft(model).dy),
      reason: 'a phone has no room for the name beside its bar',
    );
  });

  test('a long series keeps the largest value of each slice', () {
    expect(bucketMax(<double>[1, 5, 2, 4, 3, 6], 3), <double>[5, 4, 6]);
    expect(bucketMax(<double>[1, 2], 3), <double>[1, 2]);
  });

  test('gridlines step by 1, 2 or 5 times a power of ten', () {
    expect(gridStep(4), 1);
    expect(gridStep(7.9), 2);
    expect(gridStep(16.7), 5);
    expect(gridStep(35), 10);
    expect(gridStep(350), 100);
  });
}
