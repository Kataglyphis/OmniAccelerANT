@TestOn('vm')
library;

import 'dart:async';

import 'package:flutter/services.dart' show MethodCall;
import 'package:flutter_test/flutter_test.dart';
import 'package:kataglyphis_native_inference/kataglyphis_native_inference.dart';
import 'package:material_ui/material_ui.dart';
import 'package:omni_accelerant/Pages/ProfilingPage/operators_section.dart';
import 'package:omni_accelerant/Pages/ProfilingPage/profiling_chart.dart';
import 'package:omni_accelerant/Pages/ProfilingPage/profiling_tiles.dart';
import 'package:omni_accelerant/Pages/ProfilingPage/threads_section.dart';
import 'package:omni_accelerant/Pages/ProfilingPage/value_bars.dart';
import 'package:omni_accelerant/Pages/StreamPage/webcam_control.dart';
import 'package:omni_accelerant/src/inference/execution_providers.dart';
import 'package:omni_accelerant/src/profiling/profiling_recorder.dart';
import 'package:omni_accelerant/src/profiling/profiling_stats.dart';
import 'package:omni_accelerant/src/rust/api/profiling.dart'
    show LoadSample, OperatorProfile, ThreadLoad;
import 'package:omni_accelerant/src/rust/frb_generated.dart';

import 'support/profiling_page_app.dart';

/// A bar's tooltip by its text. `find.byTooltip` looks at the semantics, which a bar words by itself.
Finder _tooltip(Pattern message) => find.byWidgetPredicate(
  (Widget widget) =>
      widget is Tooltip &&
      (message is RegExp
          ? message.hasMatch(widget.message ?? '')
          : widget.message == message),
);

/// A Rust core that measures, and keeps what it was asked to.
class _FakeCore extends Fake implements RustLibApi {
  (String, String)? asked;

  @override
  String crateApiProfilingProfilingMarker() => 'probes';

  @override
  Future<OperatorProfile> crateApiProfilingProfilingOperators({
    required String modelPath,
    required String device,
  }) async {
    asked = (modelPath, device);
    return operatorProfile();
  }
}

void main() {
  testWidgets('the core\'s spans show a camera frame\'s way to the app', (
    WidgetTester tester,
  ) async {
    int clock = -100000;
    final ProfilingRecorder recorder = ProfilingRecorder(now: () => clock)
      ..start();
    addTearDown(recorder.stop);
    clock = 0;
    measureAnotherPage(recorder);
    await pumpProfilingPage(tester, recorder: recorder);
    expect(find.byType(ValueBars), findsNothing);

    measureTheWay(recorder);
    await tester.pump(const Duration(milliseconds: 500));
    expect(find.text('From the first copy to the app, median'), findsOneWidget);
    expect(
      find.textContaining('(at most 2)'),
      findsOneWidget,
      reason: 'Android hands the model no more than that',
    );
    expect(find.text('27.0 ms'), findsOneWidget);
    expect(find.textContaining('The only frame: 27.0 ms'), findsOneWidget);
    expect(find.textContaining('The model left out'), findsNothing);

    final Finder bars = find.descendant(
      of: find.byType(ValueBars),
      matching: find.byType(Container),
    );
    // Only a browser reads the picture back.
    final List<CameraPart> parts = CameraPart.values
        .where((CameraPart part) => part != CameraPart.readBack)
        .toList();
    expect(bars, findsNWidgets(parts.length));
    final Finder model = bars.at(parts.indexOf(CameraPart.model));
    expect(
      tester.getSize(model).width /
          tester.getSize(bars.at(parts.indexOf(CameraPart.waiting))).width,
      moreOrLessEquals(5),
      reason: '15 ms against 3 ms',
    );
    expect(
      tester.getTopLeft(model).dx,
      moreOrLessEquals(
        tester.getTopRight(bars.at(parts.indexOf(CameraPart.preprocess))).dx,
      ),
      reason: 'a part starts where the one before it ended',
    );
    expect(find.text('55.6 %'), findsOneWidget, reason: '15 of 27 ms');
    expect(
      _tooltip(
        'Run the model\nMedian: 15.00 ms\n90th percentile: 15.00 ms\n'
        '99th percentile: 15.00 ms\nLongest: 15.00 ms',
      ),
      findsOneWidget,
    );
    expect(
      tester
          .getSemantics(
            find.bySemanticsLabel('Run the model, 55.6 %, 15.00 ms'),
          )
          .tooltip,
      startsWith('Median: 15.00 ms'),
      reason: 'a screen reader gets each bar on its own, with its details',
    );
    const String title = 'A camera frame on its way to the app';
    expect(
      tester.getSemantics(find.text(title)).getSemanticsData().label,
      title,
      reason: 'the heading does not hold the whole card',
    );

    final Finder name = find.text('Run the model');
    expect(
      tester.getTopRight(name).dx,
      lessThanOrEqualTo(tester.getTopLeft(model).dx),
    );
    expect(find.byType(DataTable), findsOneWidget);
    expect(
      tester.getSize(find.text('Camera: copy into the video texture')).height,
      greaterThan(32),
      reason: 'a name that needs a second line gets it',
    );
    tester.platformDispatcher.textScaleFactorTestValue = 1.5;
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    await tester.pump();
    expect(
      find.byType(DataTable),
      findsNothing,
      reason: 'large text has no room for it in a wide window either',
    );
    tester.platformDispatcher.clearTextScaleFactorTestValue();
    tester.view.physicalSize = const Size(420, 4000);
    await tester.pump();
    expect(
      tester.getBottomLeft(name).dy,
      lessThanOrEqualTo(tester.getTopLeft(model).dy),
      reason: 'a phone has no room for the name beside its bar',
    );
    expect(find.byType(DataTable), findsNothing, reason: 'it would be cut off');
    expect(
      tester.getSemantics(find.text('Frames drawn')).getSemanticsData().label,
      'Frames drawn\n2',
      reason: 'a screen reader gets each figure with its name',
    );
    expect(find.textContaining('Total:\u00a015.0\u00a0· '), findsOneWidget);
    expect(
      tester.getTopLeft(find.textContaining('Frames over')).dy,
      greaterThanOrEqualTo(tester.getBottomLeft(find.text('Frames drawn')).dy),
      reason: 'one line per figure',
    );

    // Four more pictures: the model was still busy when the first two came, took the third and may take the last.
    for (final (ProfileStep step, int frame, int startUs)
        in const <(ProfileStep, int, int)>[
          (ProfileStep.capture, 8, 0),
          (ProfileStep.capture, 9, 30000),
          (ProfileStep.capture, 10, 60000),
          (ProfileStep.preprocess, 10, 62000),
          (ProfileStep.capture, 11, 90000),
        ]) {
      recorder.add(
        ProfileSpan(
          step,
          startUs: startUs,
          durationUs: 1000,
          args: <String, num>{'frame': frame},
        ),
      );
    }
    await tester.pump(const Duration(milliseconds: 500));
    expect(
      find.textContaining('left out 2 of 4 camera frames'),
      findsOneWidget,
      reason: 'the fifth may still get its turn',
    );
  });

  testWidgets('the load shows who computes, and how busy the machine is', (
    WidgetTester tester,
  ) async {
    final ProfilingRecorder recorder = ProfilingRecorder(now: () => 0)..start();
    addTearDown(recorder.stop);
    await pumpProfilingPage(tester, recorder: recorder);
    expect(find.byType(ThreadsSection), findsNothing);

    recorder.addLoad(
      const <LoadSample>[
        LoadSample(
          atUs: 500000,
          appCpu: 10,
          machineCpu: 40,
          appMemoryMib: 300,
          gpu: 60,
          gpuMemoryMib: 2048,
        ),
        LoadSample(atUs: 1500000, appCpu: 20, appMemoryMib: 310),
      ],
      <ThreadLoad>[
        const ThreadLoad(
          name: 'worker',
          threads: 4,
          cpuMs: 1800,
          coreShare: 90,
        ),
        const ThreadLoad(name: '', threads: 1, cpuMs: 900, coreShare: 45),
        for (int i = 0; i < ThreadsSection.named; i++)
          ThreadLoad(name: 'small $i', threads: 1, cpuMs: 20, coreShare: 1),
      ],
    );
    await tester.pump(const Duration(milliseconds: 500));
    expect(find.textContaining('Time per step'), findsNothing);
    expect(find.text('Processor, this app, mean of all cores'), findsOneWidget);
    expect(
      find.text('16.7 %'),
      findsOneWidget,
      reason: '10 % for half a second, then 20 % for a whole one',
    );
    expect(
      find.descendant(
        of: find.byType(ProfilingTiles),
        matching: find.text('60.0 %'),
      ),
      findsOneWidget,
      reason: 'the card\'s mean',
    );

    expect(find.text('worker (4 threads)'), findsOneWidget);
    expect(find.text('Without a name'), findsOneWidget);
    expect(find.text('small 9'), findsOneWidget);
    expect(find.text('small 10'), findsNothing);
    expect(find.text('All others'), findsOneWidget);
    expect(find.text('2.0 %'), findsOneWidget, reason: 'two others of 1 %');
    expect(
      _tooltip('worker (4 threads)\n1.8 s of CPU time in 4 threads'),
      findsOneWidget,
    );
    final Finder busiest = find
        .descendant(
          of: find.byType(ValueBars),
          matching: find.byType(Container),
        )
        .first;
    final double track = tester
        .getSize(find.ancestor(of: busiest, matching: find.byType(Align)).first)
        .width;
    expect(
      tester.getSize(busiest).width,
      moreOrLessEquals(0.9 * track, epsilon: 0.01),
      reason: 'a full bar is a whole core',
    );

    final List<ProfilingChart> charts = tester
        .widgetList<ProfilingChart>(find.byType(ProfilingChart))
        .toList();
    expect(
      charts.first.series.map(
        (s) => (s.label, s.points.map((p) => '${p.at}: ${p.value}').join(' ')),
      ),
      <(String, String)>[
        ('Processor, this app', '0.5: 10.0 1.5: 20.0'),
        ('Processor, all programs', '0.5: 40.0'),
        ('Graphics card, all programs', '0.5: 60.0'),
      ],
    );
    expect(charts.last.series, hasLength(2));
    expect(charts.last.format(2048), '2,048 MiB');
  });

  testWidgets('threads far below the busiest share one bar', (
    WidgetTester tester,
  ) async {
    final ProfilingRecorder recorder = ProfilingRecorder(now: () => 0)..start();
    addTearDown(recorder.stop);
    recorder.addLoad(
      const <LoadSample>[LoadSample(atUs: 0, appCpu: 10, appMemoryMib: 300)],
      const <ThreadLoad>[
        ThreadLoad(name: 'busy', threads: 1, cpuMs: 900, coreShare: 90),
        ThreadLoad(name: 'idle', threads: 1, cpuMs: 5, coreShare: 0.5),
        ThreadLoad(name: 'asleep', threads: 2, cpuMs: 0, coreShare: 0),
      ],
    );
    await pumpProfilingPage(tester, recorder: recorder);
    expect(find.text('busy'), findsOneWidget);
    expect(find.text('idle'), findsNothing);
    expect(
      _tooltip('All others\n5.0 ms of CPU time in 3 threads'),
      findsOneWidget,
    );
  });

  testWidgets('a press measures the operators, without any recording', (
    WidgetTester tester,
  ) async {
    final List<Completer<OperatorProfile>> asked =
        <Completer<OperatorProfile>>[];
    await pumpProfilingPage(
      tester,
      recorder: ProfilingRecorder(now: () => 0),
      measureOperators: () {
        asked.add(Completer<OperatorProfile>());
        return asked.last.future;
      },
    );
    expect(find.text('Nothing recorded yet.'), findsOneWidget);
    expect(find.byType(ValueBars), findsNothing);

    await tester.tap(find.text('Measure'));
    await tester.pump();
    await tester.tap(find.text('Measuring'));
    expect(asked, hasLength(1), reason: 'one measurement at a time');
    asked.last.complete(operatorProfile());
    await tester.pump();
    await tester.pump();
    expect(
      find.text('detector.onnx on cpu: 20.0 ms per run, the mean of 20 runs.'),
      findsOneWidget,
    );
    expect(find.text('Conv'), findsOneWidget, reason: 'one provider, no name');
    expect(find.text('10.00 ms'), findsOneWidget);
    expect(find.text('50 % · 60×'), findsOneWidget);
    expect(_tooltip('Conv\n50.0 % of the run, 60 calls'), findsOneWidget);
    expect(_tooltip('Other0\n2.5 % of the run, one call'), findsOneWidget);
    expect(find.text('Between the operations'), findsOneWidget);
    expect(find.text('8.50 ms'), findsOneWidget);
    expect(find.textContaining('graphics card'), findsNothing);
    expect(find.text('/stem/Conv'), findsOneWidget);
    final Finder bars = find.descendant(
      of: find.byType(ValueBars),
      matching: find.byType(Container),
    );
    double share(Finder bar) =>
        tester.getSize(bar).width /
        tester
            .getSize(find.ancestor(of: bar, matching: find.byType(Align)).first)
            .width;
    expect(share(bars.first), moreOrLessEquals(1));
    expect(
      share(bars.last),
      moreOrLessEquals(0.1),
      reason: '1 ms on the scale of the 10 ms above it',
    );
    expect(
      tester.getBottomLeft(find.text('/stem/Conv')).dy,
      lessThanOrEqualTo(tester.getTopLeft(bars.last).dy),
      reason: 'a call has a long name, which stands above its bar',
    );

    await tester.tap(find.text('Measure'));
    asked.last.completeError('no such device');
    await tester.pump();
    await tester.pump();
    expect(
      find.text('The model could not be measured: no such device'),
      findsOneWidget,
    );
    expect(find.text('/stem/Conv'), findsOneWidget, reason: 'the last figures');
  });

  testWidgets('it measures the live camera page\'s model on its device', (
    WidgetTester tester,
  ) async {
    final _FakeCore core = _FakeCore();
    RustLib.initMock(api: core);
    addTearDown(RustLib.dispose);
    WebcamControl.instance
      ..modelPath = 'models/cat.onnx'
      ..chosenDevice.value = 'cuda';
    addTearDown(
      () => WebcamControl.instance
        ..modelPath = ''
        ..chosenDevice.value = autoDevice,
    );
    await pumpProfilingPage(tester, recorder: ProfilingRecorder(now: () => 0));
    await tester.tap(find.text('Measure'));
    await tester.pump();
    expect(core.asked, ('models/cat.onnx', 'cuda'));
    await tester.pump();
    expect(find.text('Conv'), findsOneWidget);
  }, variant: TargetPlatformVariant.only(TargetPlatform.linux));

  testWidgets('on Android it measures the model that the APK brought', (
    WidgetTester tester,
  ) async {
    final _FakeCore core = _FakeCore();
    RustLib.initMock(api: core);
    addTearDown(RustLib.dispose);
    void plugin(Future<Object?> Function(MethodCall call)? answer) => tester
        .binding
        .defaultBinaryMessenger
        .setMockMethodCallHandler(NativeInferenceChannel.channel, answer);
    plugin(
      (MethodCall call) async =>
          call.method == 'detectorModel' ? '/files/detector.onnx' : null,
    );
    addTearDown(() => plugin(null));
    await pumpProfilingPage(tester, recorder: ProfilingRecorder(now: () => 0));
    await tester.tap(find.text('Measure'));
    await tester.pump();
    await tester.pump();
    expect(core.asked, ('/files/detector.onnx', autoDevice));
  }, variant: TargetPlatformVariant.only(TargetPlatform.android));

  testWidgets('it does not measure into a running recording', (
    WidgetTester tester,
  ) async {
    int clock = 0;
    int asked = 0;
    final ProfilingRecorder recorder = ProfilingRecorder(now: () => clock);
    addTearDown(recorder.stop);
    await pumpProfilingPage(
      tester,
      recorder: recorder,
      measureOperators: () async {
        asked++;
        return operatorProfile();
      },
    );
    await tester.tap(find.text('Measure'));
    await tester.pump();
    await tester.pump();
    await tester.tap(find.text('Record'));
    measureAnotherPage(recorder);
    await tester.pump(const Duration(milliseconds: 500));
    expect(find.text('Stop the recording first.'), findsOneWidget);
    expect(find.text('Conv'), findsOneWidget, reason: 'the result stays');
    await tester.tap(find.text('Measure'));
    clock += 1000000;
    await tester.pump(const Duration(milliseconds: 500));
    expect(asked, 1);
  });

  testWidgets('no recording starts while the operations are timed', (
    WidgetTester tester,
  ) async {
    final ProfilingRecorder recorder = ProfilingRecorder(now: () => 0);
    addTearDown(recorder.stop);
    final Completer<OperatorProfile> result = Completer<OperatorProfile>();
    await pumpProfilingPage(
      tester,
      recorder: recorder,
      measureOperators: () => result.future,
    );
    await tester.tap(find.text('Measure'));
    await tester.pump();
    await tester.tap(find.text('Record'));
    expect(recorder.recording, isFalse);
    result.complete(operatorProfile());
    await tester.pump();
    await tester.pump();
    await tester.tap(find.text('Record'));
    expect(recorder.recording, isTrue);
  });

  testWidgets('a card\'s operators say what their time leaves out', (
    WidgetTester tester,
  ) async {
    const int others = OperatorsSection.namedOperators + 1;
    await pumpProfilingPage(
      tester,
      recorder: ProfilingRecorder(now: () => 0),
      measureOperators: () async =>
          operatorProfile(provider: 'directml', others: others),
    );
    await tester.tap(find.text('Measure'));
    await tester.pump();
    await tester.pump();
    expect(
      find.textContaining('includes the wait for the graphics card'),
      findsOneWidget,
    );
    expect(find.textContaining('What ends in (CPU)'), findsOneWidget);
    expect(_tooltip(RegExp('here also the wait for the card')), findsOneWidget);
    expect(find.text('Conv (CPU)'), findsOneWidget);
    expect(find.text('Other10 (Dml)'), findsOneWidget);
    expect(find.textContaining('Other11'), findsNothing);
    expect(find.text('All other kinds'), findsOneWidget);
    expect(
      _tooltip('All other kinds\n5.0 % of the run, 2 calls'),
      findsOneWidget,
    );
  });

  testWidgets('where the card computes everything nothing is said of (CPU)', (
    WidgetTester tester,
  ) async {
    await pumpProfilingPage(
      tester,
      recorder: ProfilingRecorder(now: () => 0),
      measureOperators: () async =>
          operatorProfile(provider: 'directml', convOn: 'DmlExecutionProvider'),
    );
    await tester.tap(find.text('Measure'));
    await tester.pump();
    await tester.pump();
    expect(find.text('Conv'), findsOneWidget);
    expect(find.textContaining('What ends in (CPU)'), findsNothing);
  });
}
