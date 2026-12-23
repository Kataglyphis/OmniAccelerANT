@TestOn('vm')
library;

import 'dart:convert';
import 'dart:typed_data';
import 'dart:ui' show FrameTiming, PointerDeviceKind;

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:omni_accelerant/Pages/ProfilingPage/operators_section.dart';
import 'package:omni_accelerant/Pages/ProfilingPage/profiling_chart.dart';
import 'package:omni_accelerant/src/profiling/profiling_figures.dart';
import 'package:omni_accelerant/src/profiling/profiling_recorder.dart';
import 'package:omni_accelerant/src/profiling/trace_export.dart';
import 'package:omni_accelerant/src/rust/api/profiling.dart'
    show LoadSample, ThreadLoad;

import 'support/profiling_page_app.dart';

void main() {
  testWidgets('record, measure, stop and export', (WidgetTester tester) async {
    int clock = 0;
    final ProfilingRecorder recorder = ProfilingRecorder(now: () => clock);
    addTearDown(recorder.stop);
    final SavedFiles files = SavedFiles();
    await pumpProfilingPage(tester, recorder: recorder, files: files);
    expect(find.text('Nothing recorded yet.'), findsOneWidget);
    expect(
      find.byType(OperatorsSection),
      findsNothing,
      reason: 'no Rust core here',
    );
    expect(find.textContaining('this build does not measure'), findsOneWidget);
    expect(find.textContaining('Debug build:'), findsOneWidget);
    expect(
      tester.widget<OutlinedButton>(find.byType(OutlinedButton)).onPressed,
      isNull,
    );

    await tester.tap(find.text('Record'));
    await tester.pump();
    expect(recorder.recording, isTrue);
    expect(find.text('Recording, 0 s'), findsOneWidget);

    recorder.pageVisible(visible: false);
    clock = 2000000;
    measureAnotherPage(recorder);
    await tester.pump(const Duration(milliseconds: 500));
    expect(find.text('Recording, 2 s'), findsOneWidget);
    expect(find.text('Frames drawn'), findsOneWidget);
    expect(find.text('1 (50.0 %)'), findsOneWidget, reason: 'the 90 ms raster');
    expect(find.text('29.5'), findsOneWidget);
    expect(find.text('120.0 ms'), findsOneWidget);
    expect(find.text('20.0'), findsOneWidget);
    expect(find.text('Time per step, in milliseconds'), findsOneWidget);
    final Finder answer = find.text('Language model: whole answer');
    expect(find.text('1,000.0'), findsOneWidget, reason: 'its total');
    expect(find.text('50.0 %'), findsOneWidget, reason: 'of the 2 s');
    expect(
      tester.getTopLeft(answer).dy,
      lessThan(
        tester.getTopLeft(find.text('Interface: draw a frame').first).dy,
      ),
      reason: 'what took the largest share comes first',
    );
    expect(find.byType(ProfilingChart), findsNWidgets(2));

    recorder.addLoad(
      const <LoadSample>[
        LoadSample(atUs: 1000000, appCpu: 10, appMemoryMib: 300),
      ],
      const <ThreadLoad>[
        ThreadLoad(name: 'busy', threads: 1, cpuMs: 900, coreShare: 90),
      ],
    );
    await tester.tap(find.text('Stop'));
    await tester.pump();
    expect(recorder.recording, isFalse);
    expect(find.textContaining('Recorded 2 s.'), findsOneWidget);
    await tester.pump(const Duration(seconds: 2));

    await tester.tap(find.text('Export trace'));
    await tester.pump();
    final (String name, String type, Uint8List bytes) = files.saved.single;
    expect(name, matches(r'^omni-profile-\d{4}-\d\d-\d\dT[\d-]+\.json$'));
    expect(type, 'application/json');
    expect(
      utf8.decode(bytes),
      chromeTrace(
        recorder.spans,
        load: recorder.load,
        threads: recorder.threads,
      ),
      reason: 'the whole recording, its load and its threads too',
    );
  });

  testWidgets('a double click neither stops at once nor starts over', (
    WidgetTester tester,
  ) async {
    int clock = 0;
    final ProfilingRecorder recorder = ProfilingRecorder(now: () => clock);
    addTearDown(recorder.stop);
    await pumpProfilingPage(tester, recorder: recorder);
    await tester.tap(find.text('Record'));
    await tester.pump();
    clock += 200000;
    await tester.tap(find.text('Stop'));
    expect(recorder.recording, isTrue);
    clock += 400000;
    measureAnotherPage(recorder);
    await tester.tap(find.text('Stop'));
    // The look at the whole recording takes longer than a double click, whose second half waits for it.
    tester.binding.scheduleFrameCallback((_) => clock += 600000);
    await tester.pump();
    await tester.tap(find.text('Record again'));
    expect(recorder.recording, isFalse);
    expect(recorder.spans, isNotEmpty);
    clock += 500000;
    await tester.tap(find.text('Record again'));
    expect(recorder.recording, isTrue);
    expect(recorder.spans, isEmpty);
  });

  testWidgets('a long recording says how much of it the steps cover', (
    WidgetTester tester,
  ) async {
    int seconds = 0;
    final ProfilingRecorder recorder = ProfilingRecorder(
      capacity: 2,
      now: () => seconds * 1000000,
    )..start();
    addTearDown(recorder.stop);
    void detect(int at) {
      seconds = at;
      recorder.addDetection(1000, frame: at, fps: 1, detections: 0);
    }

    detect(10);
    await pumpProfilingPage(tester, recorder: recorder);
    expect(find.text('Recording, 10 s'), findsOneWidget);
    expect(find.textContaining('are kept from the last'), findsNothing);

    detect(20);
    detect(30);
    await tester.pump(const Duration(milliseconds: 500));
    expect(find.text('Recording, 30 s'), findsOneWidget);
    expect(find.textContaining('are kept from the last 11 s'), findsOneWidget);
    final ChartSeries line = tester
        .widget<ProfilingChart>(find.byType(ProfilingChart))
        .series
        .single;
    expect(line.points.map((TimedValue point) => point.at), <double>[
      9,
      19,
      29,
    ], reason: 'the chart shows the whole recording');
  });

  testWidgets('a failed export says why', (WidgetTester tester) async {
    final ProfilingRecorder recorder = ProfilingRecorder(now: () => 0)..start();
    addTearDown(recorder.stop);
    measureAnotherPage(recorder);
    await pumpProfilingPage(
      tester,
      recorder: recorder,
      files: SavedFiles(error: StateError('disk full')),
    );
    await tester.tap(find.text('Export trace'));
    await tester.pump();
    expect(
      find.text('The trace could not be saved: Bad state: disk full'),
      findsOneWidget,
    );
  });

  testWidgets('a recording that lost nothing does not say that it did', (
    WidgetTester tester,
  ) async {
    int clock = 0;
    // The real clock moves on between two reads.
    final ProfilingRecorder recorder = ProfilingRecorder(now: () => clock++)
      ..start();
    addTearDown(recorder.stop);
    measureAnotherPage(recorder);
    await pumpProfilingPage(tester, recorder: recorder);
    expect(find.text('Stop'), findsOneWidget);
    expect(find.textContaining('are kept from the last'), findsNothing);
  });

  testWidgets('after a look that took long the next one waits longer', (
    WidgetTester tester,
  ) async {
    int clock = 0;
    final ProfilingRecorder recorder = ProfilingRecorder(now: () => clock)
      ..start();
    addTearDown(recorder.stop);
    await pumpProfilingPage(tester, recorder: recorder);
    // This look takes 100 ms, so the next one comes two seconds after it.
    tester.binding.addPostFrameCallback((_) => clock = 100000);
    await tester.pump(const Duration(milliseconds: 500));
    measureAnotherPage(recorder);
    await tester.pump(const Duration(milliseconds: 1999));
    expect(find.text('Nothing recorded yet.'), findsOneWidget);
    await tester.pump(const Duration(milliseconds: 1));
    expect(find.text('Nothing recorded yet.'), findsNothing);
  });

  testWidgets('a look that waited for the window does not slow the next one', (
    WidgetTester tester,
  ) async {
    int clock = 0;
    final ProfilingRecorder recorder = ProfilingRecorder(now: () => clock)
      ..start();
    addTearDown(recorder.stop);
    await pumpProfilingPage(tester, recorder: recorder);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.hidden);
    await tester.pump(const Duration(milliseconds: 500));
    clock = 60000000;
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await tester.pump();
    expect(find.text('Recording, 60 s'), findsOneWidget);
    clock = 61000000;
    await tester.pump(const Duration(milliseconds: 500));
    expect(find.text('Recording, 61 s'), findsOneWidget);
  });

  testWidgets('an off-screen page does not rebuild over its measurement', (
    WidgetTester tester,
  ) async {
    final ValueNotifier<bool> visible = ValueNotifier<bool>(false);
    addTearDown(visible.dispose);
    int reads = 0;
    final ProfilingRecorder recorder = ProfilingRecorder(
      now: () {
        reads++;
        return 0;
      },
    )..start();
    addTearDown(recorder.stop);
    await pumpProfilingPage(tester, recorder: recorder, visible: visible);
    expect(find.text('Stop'), findsOneWidget, reason: 'it resumes following');

    measureAnotherPage(recorder);
    final int before = reads;
    await tester.pump(const Duration(seconds: 1));
    expect(reads, before, reason: 'a hidden page asks for no frame');
    expect(find.text('Nothing recorded yet.'), findsOneWidget);

    visible.value = true;
    await tester.pump();
    expect(find.text('Time per step, in milliseconds'), findsOneWidget);
  });

  testWidgets('leaving the page does not work it out once more', (
    WidgetTester tester,
  ) async {
    final ValueNotifier<bool> visible = ValueNotifier<bool>(true);
    addTearDown(visible.dispose);
    final ProfilingRecorder recorder = ProfilingRecorder(now: () => 0)..start();
    addTearDown(recorder.stop);
    await pumpProfilingPage(tester, recorder: recorder, visible: visible);
    measureAnotherPage(recorder);
    visible.value = false;
    await tester.pump();
    expect(find.text('Nothing recorded yet.'), findsOneWidget);
  });

  testWidgets('the page\'s own frames do not count', (
    WidgetTester tester,
  ) async {
    int clock = 0;
    final ValueNotifier<bool> visible = ValueNotifier<bool>(true);
    addTearDown(visible.dispose);
    final ProfilingRecorder recorder = ProfilingRecorder(now: () => clock)
      ..start();
    addTearDown(recorder.stop);
    await pumpProfilingPage(tester, recorder: recorder, visible: visible);
    clock = 101000;
    visible.value = false;
    await tester.pump();
    clock = 301000;
    visible.value = true;
    await tester.pump();
    // The engine reports the frames late. Each switch happens 1 ms into a frame's build.
    recorder.addFrames(<FrameTiming>[
      frameTiming(1, atUs: 50000),
      frameTiming(2, atUs: 100000),
      frameTiming(3, atUs: 200000),
      frameTiming(4, atUs: 300000),
      frameTiming(5, atUs: 400000),
    ]);
    expect(
      recorder.spans
          .where((ProfileSpan span) => span.step == ProfileStep.uiBuild)
          .map((ProfileSpan span) => span.args['frame']),
      <int>[2, 3],
      reason: 'the frame that opens the next page is that page\'s',
    );
  });

  testWidgets('the mouse reads a chart', (WidgetTester tester) async {
    int clock = 0;
    final ProfilingRecorder recorder = ProfilingRecorder(now: () => clock)
      ..start();
    addTearDown(recorder.stop);
    measureAnotherPage(recorder);
    clock = 1000000;
    tester.view.display.refreshRate = 120;
    addTearDown(tester.view.display.reset);
    await pumpProfilingPage(tester, recorder: recorder);

    final Finder chart = find.byType(ProfilingChart).first;
    Finder told(String text) =>
        find.descendant(of: chart, matching: find.text(text));
    expect(told('Budget 8.3 ms at 120 Hz'), findsOneWidget);
    expect(told('The language model answers'), findsNothing);
    expect(told('Highest value'), findsOneWidget);
    expect(told('90.0 ms'), findsOneWidget);
    expect(told('2.0 ms'), findsOneWidget);

    final Rect plot = tester.getRect(
      find.descendant(of: chart, matching: find.byType(CustomPaint)).last,
    );
    final TestGesture mouse = await tester.createGesture(
      kind: PointerDeviceKind.mouse,
    );
    addTearDown(mouse.removePointer);
    await mouse.addPointer(location: Offset.zero);
    await mouse.moveTo(plot.centerLeft + const Offset(1, 0));
    await tester.pump();
    expect(told('At 0.3 s'), findsOneWidget, reason: 'the nearest frame');
    expect(told('4.0 ms'), findsOneWidget);
    await mouse.moveTo(Offset.zero);
    await tester.pump();
    expect(told('Highest value'), findsOneWidget);
  });

  testWidgets('a finger reads a chart where it taps or draws sideways', (
    WidgetTester tester,
  ) async {
    int clock = 0;
    final ProfilingRecorder recorder = ProfilingRecorder(now: () => clock)
      ..start();
    addTearDown(recorder.stop);
    measureAnotherPage(recorder);
    clock = 1000000;
    await pumpProfilingPage(tester, recorder: recorder);
    // The narrowest phone with the largest text: the line above the plot has to shrink there.
    tester.view.physicalSize = const Size(320, 800);
    tester.platformDispatcher.textScaleFactorTestValue = 2;
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    await tester.pump();
    expect(
      tester.getSize(find.text('1 (50.0 %)')).width,
      greaterThan(300),
      reason: 'a figure shrinks before it wraps or is cut off',
    );
    final Finder chart = find.byType(ProfilingChart).first;
    await tester.ensureVisible(chart);
    await tester.pump();
    Finder told(String text) =>
        find.descendant(of: chart, matching: find.text(text));
    Rect plot() => tester.getRect(
      find.descendant(of: chart, matching: find.byType(CustomPaint)).last,
    );
    final Rect before = plot();
    await tester.tapAt(before.centerRight - const Offset(1, 0));
    await tester.pump();
    expect(told('At 0.5 s'), findsOneWidget);
    expect(told('90.0 ms'), findsOneWidget);
    expect(plot(), before, reason: 'the chart stays where the finger is');

    await tester.tapAt(before.topLeft - const Offset(0, 10));
    await tester.pump();
    expect(told('Highest value'), findsOneWidget);
    await tester.dragFrom(before.center, const Offset(0, -60));
    await tester.pump();
    final Rect scrolled = plot();
    expect(scrolled.top, lessThan(before.top));
    expect(
      told('Highest value'),
      findsOneWidget,
      reason: 'a swipe scrolls the page and reads nothing',
    );
    await tester.dragFrom(
      scrolled.centerRight - const Offset(1, 0),
      Offset(-scrolled.width, 0),
    );
    await tester.pump();
    expect(told('At 0.3 s'), findsOneWidget);
  });

  testWidgets('a display that tells no refresh rate is taken for 60 Hz', (
    WidgetTester tester,
  ) async {
    final ProfilingRecorder recorder = ProfilingRecorder(now: () => 0)..start();
    addTearDown(recorder.stop);
    measureAnotherPage(recorder);
    tester.view.display.refreshRate = 0;
    addTearDown(tester.view.display.reset);
    await pumpProfilingPage(tester, recorder: recorder);
    expect(find.text('Budget 16.7 ms, assuming 60 Hz'), findsOneWidget);
    expect(find.text('Frames over the budget of 16.7 ms'), findsOneWidget);
  });

  testWidgets('the rate is the recording\'s median, not its last value', (
    WidgetTester tester,
  ) async {
    int clock = 0;
    final ProfilingRecorder recorder = ProfilingRecorder(now: () => clock)
      ..start();
    addTearDown(recorder.stop);
    // The first results of a camera have no rate yet.
    for (final double fps in <double>[0, 0, 30, 28, 4]) {
      clock += 1000000;
      recorder.addDetection(10, frame: 1, fps: fps, detections: 0);
    }
    await pumpProfilingPage(tester, recorder: recorder);
    expect(find.text('28.0'), findsOneWidget);
  });

  testWidgets('a rate that nothing tells is left out', (
    WidgetTester tester,
  ) async {
    final ProfilingRecorder recorder = ProfilingRecorder(now: () => 0)..start();
    addTearDown(recorder.stop);
    recorder
      ..addDetection(0, frame: 1, fps: 0, detections: 0)
      ..addAnswer(
        -100000,
        timeToFirstTokenMs: 100,
        tokens: 1,
        tokensPerSecond: 0,
      );
    await pumpProfilingPage(tester, recorder: recorder);
    expect(find.text('First token, last answer'), findsOneWidget);
    expect(find.text('Tokens per second, last answer'), findsNothing);
    expect(find.text('Detection per camera frame, median'), findsOneWidget);
    expect(
      find.textContaining('Camera frames through the model'),
      findsNothing,
    );
  });

  testWidgets('the page goes from the whole to its parts, and then over time', (
    WidgetTester tester,
  ) async {
    int clock = -100000;
    final ProfilingRecorder recorder = ProfilingRecorder(now: () => clock)
      ..start();
    addTearDown(recorder.stop);
    clock = 0;
    measureAnotherPage(recorder);
    measureTheWay(recorder);
    clock = 2900000;
    recorder
      ..addAnswer(
        900000,
        timeToFirstTokenMs: 100,
        tokens: 5,
        tokensPerSecond: 5,
      )
      ..addLoad(
        const <LoadSample>[
          LoadSample(atUs: 1000000, appCpu: 10, appMemoryMib: 300),
        ],
        const <ThreadLoad>[
          ThreadLoad(name: 'busy', threads: 1, cpuMs: 900, coreShare: 90),
        ],
      );
    clock = 9900000;
    await pumpProfilingPage(
      tester,
      recorder: recorder,
      measureOperators: () async => operatorProfile(),
    );
    final List<double> tops = <double>[
      for (final String title in <String>[
        'Frames drawn',
        'Time per step, in milliseconds',
        'A camera frame on its way to the app',
        'Inside the detection model',
        'Which threads of the app compute',
        'Frame times',
        'Detection per camera frame',
        'Load, in percent of the whole machine',
        'Memory',
      ])
        tester.getTopLeft(find.text(title)).dy,
    ];
    expect(tops, tops.toList()..sort());

    final List<ProfilingChart> charts = tester
        .widgetList<ProfilingChart>(find.byType(ProfilingChart))
        .toList();
    expect(
      charts.map((ProfilingChart chart) => (chart.seconds, chart.cut)),
      <(double, bool)>[(10, true), (10, true), (10, false), (10, false)],
      reason: 'one axis for all, and only times are cut',
    );
    for (final ProfilingChart chart in charts) {
      expect(chart.answers, <(double, double)>[(0, 0.1), (1, 3)]);
    }
    expect(find.text('The language model answers'), findsNWidgets(4));
    expect(find.textContaining('(at most 2)'), findsNothing);
  }, variant: TargetPlatformVariant.only(TargetPlatform.linux));
}
