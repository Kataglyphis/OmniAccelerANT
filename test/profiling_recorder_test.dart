import 'dart:convert';
import 'dart:ui' show FrameTiming;

import 'package:flutter_test/flutter_test.dart';
import 'package:omni_accelerant/src/profiling/profiling_recorder.dart';
import 'package:omni_accelerant/src/profiling/profiling_stats.dart';
import 'package:omni_accelerant/src/profiling/trace_export.dart';

FrameTiming _frame(int number, {required int buildStartUs}) => FrameTiming(
  vsyncStart: buildStartUs - 100,
  buildStart: buildStartUs,
  buildFinish: buildStartUs + 3000,
  rasterStart: buildStartUs + 3500,
  rasterFinish: buildStartUs + 8500,
  rasterFinishWallTime: buildStartUs + 8500,
  frameNumber: number,
);

ProfileSpan _span(ProfileStep step, int durationUs, {int frame = 0}) =>
    ProfileSpan(
      step,
      startUs: 0,
      durationUs: durationUs,
      args: <String, num>{'frame': frame},
    );

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('nothing is kept before the start or after the stop', () {
    int clock = 10000;
    final ProfilingRecorder recorder = ProfilingRecorder(now: () => clock);
    recorder.addDetection(5, fps: 30, detections: 1);
    expect(recorder.spans, isEmpty);
    recorder.start();
    addTearDown(recorder.stop);
    recorder.addDetection(5, fps: 30, detections: 1);
    clock = 12000;
    recorder.stop();
    recorder.stop();
    recorder.addDetection(5, fps: 30, detections: 1);
    final ProfileSpan span = recorder.spans.single;
    expect(
      (span.step, span.startUs, span.durationUs),
      (ProfileStep.detection, 5000, 5000),
    );
    clock = 99000;
    expect(recorder.elapsed, const Duration(microseconds: 2000));
  });

  test('a second start keeps the running recording, a new one clears it', () {
    final ProfilingRecorder recorder = ProfilingRecorder(now: () => 10000);
    recorder.start();
    addTearDown(recorder.stop);
    recorder.addAnswer(
      9000,
      timeToFirstTokenMs: 120,
      tokens: 40,
      tokensPerSecond: 20,
    );
    recorder.start();
    expect(recorder.spans.single.durationUs, 1000);
    expect(recorder.spans.single.args['tokens_per_second'], 20);
    recorder
      ..stop()
      ..start();
    expect(recorder.spans, isEmpty);
    expect(recorder.recording, isTrue);
  });

  test('a full ring drops its oldest span', () {
    final ProfilingRecorder recorder = ProfilingRecorder(
      capacity: 2,
      now: () => 0,
    );
    recorder.start();
    addTearDown(recorder.stop);
    for (final int us in <int>[1, 2, 3]) {
      recorder.add(_span(ProfileStep.uiBuild, us));
    }
    expect(recorder.spans.map((s) => s.durationUs), <int>[2, 3]);
  });

  test('a frame becomes a build and a raster span; older frames do not', () {
    final ProfilingRecorder recorder = ProfilingRecorder(now: () => 10000);
    recorder.start();
    addTearDown(recorder.stop);
    recorder.addFrames(<FrameTiming>[
      _frame(1, buildStartUs: 5000),
      _frame(2, buildStartUs: 20000),
    ]);
    expect(
      recorder.spans.map(
        (s) => (s.step, s.startUs, s.durationUs, s.args['frame']),
      ),
      <(ProfileStep, int, int, num)>[
        (ProfileStep.uiBuild, 20000, 3000, 2),
        (ProfileStep.raster, 23500, 5000, 2),
      ],
    );
  });

  testWidgets('the engine\'s frame reports reach a running recording only', (
    WidgetTester tester,
  ) async {
    final ProfilingRecorder recorder = ProfilingRecorder(now: () => 0);
    recorder.start();
    tester.binding.platformDispatcher.onReportTimings!(<FrameTiming>[
      _frame(1, buildStartUs: 100),
    ]);
    expect(recorder.spans, hasLength(2));
    recorder.stop();
    tester.binding.platformDispatcher.onReportTimings?.call(<FrameTiming>[
      _frame(2, buildStartUs: 200),
    ]);
    expect(recorder.spans, hasLength(2));
  });

  test('the percentiles are nearest ranks', () {
    expect(StepStats.of(const <int>[]), isNull);
    final StepStats few = StepStats.of(<int>[4, 1, 3, 2])!;
    expect(
      (few.count, few.medianUs, few.p90Us, few.maxUs, few.totalUs),
      (4, 2, 4, 4, 10),
    );
    final StepStats many = StepStats.of(<int>[
      for (int us = 100; us > 0; us--) us,
    ])!;
    expect((many.medianUs, many.p90Us, many.p99Us), (50, 90, 99));
  });

  test('a frame over budget counts once, and other steps not at all', () {
    expect(
      framesOverBudget(<ProfileSpan>[
        _span(ProfileStep.uiBuild, 20000, frame: 1),
        _span(ProfileStep.raster, 20000, frame: 1),
        _span(ProfileStep.uiBuild, 1000, frame: 2),
        _span(ProfileStep.detection, 90000, frame: 3),
      ], 16667),
      1,
    );
  });

  test('the trace names a track per step and times each span', () {
    final Map<String, dynamic> trace = jsonDecode(
      chromeTrace(<ProfileSpan>[
        const ProfileSpan(
          ProfileStep.raster,
          startUs: 7,
          durationUs: 3,
          args: <String, num>{'frame': 4},
        ),
      ]),
    ) as Map<String, dynamic>;
    expect(trace['otherData'], <String, dynamic>{'producer': profilingMarker});
    final List<dynamic> events = trace['traceEvents'] as List<dynamic>;
    expect(events, hasLength(ProfileStep.values.length + 1));
    expect(
      events.take(ProfileStep.values.length).map((e) => (e as Map)['ph']),
      everyElement('M'),
    );
    expect(events.last, <String, dynamic>{
      'name': 'raster',
      'cat': 'omni',
      'ph': 'X',
      'pid': 1,
      'tid': 2,
      'ts': 7,
      'dur': 3,
      'args': <String, dynamic>{'frame': 4},
    });
  });
}
