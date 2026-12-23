import 'dart:convert';
import 'dart:ui' show FrameTiming;

import 'package:flutter_test/flutter_test.dart';
import 'package:omni_accelerant/src/profiling/profiling_recorder.dart';
import 'package:omni_accelerant/src/profiling/profiling_stats.dart';
import 'package:omni_accelerant/src/profiling/trace_export.dart';
import 'package:omni_accelerant/src/rust/api/profiling.dart'
    show LoadSample, ThreadLoad;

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

/// One camera frame's spans, as the core and the arriving result leave them: 27 ms from the camera to the app.
List<ProfileSpan> _way(int frame, {int startUs = 1000, bool texture = true}) {
  ProfileSpan span(ProfileStep step, int offsetUs, int durationUs) =>
      ProfileSpan(
        step,
        startUs: startUs + offsetUs,
        durationUs: durationUs,
        args: <String, num>{'frame': frame},
      );
  return <ProfileSpan>[
    // The result arrives before the core's spans do: they move over in batches.
    span(ProfileStep.detection, 7000, 20000),
    span(ProfileStep.capture, 0, 1000),
    if (texture) span(ProfileStep.display, 1100, 900),
    span(ProfileStep.preprocess, 5000, 3000),
    span(ProfileStep.model, 8000, 15000),
    span(ProfileStep.postprocess, 23000, 2000),
    span(ProfileStep.publish, 25000, 100),
  ];
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('nothing is kept before the start or after the stop', () {
    int clock = 10000;
    final ProfilingRecorder recorder = ProfilingRecorder(now: () => clock);
    recorder.addDetection(5, frame: 1, fps: 30, detections: 1);
    expect(recorder.spans, isEmpty);
    recorder.start();
    addTearDown(recorder.stop);
    clock = 12000;
    recorder.addDetection(5, frame: 1, fps: 30, detections: 1);
    expect(recorder.spans, isEmpty, reason: 'it ran when the recording began');
    clock = 20000;
    recorder.addDetection(5, frame: 2, fps: 30, detections: 1);
    recorder.stop();
    recorder.stop();
    recorder.addDetection(5, frame: 3, fps: 30, detections: 1);
    final ProfileSpan span = recorder.spans.single;
    expect(
      (span.step, span.startUs, span.durationUs),
      (ProfileStep.detection, 15000, 5000),
    );
    clock = 99000;
    expect(recorder.elapsed, const Duration(microseconds: 10000));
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

  test('a full ring covers only the end of the recording', () {
    int clock = 1000;
    final ProfilingRecorder recorder = ProfilingRecorder(
      capacity: 2,
      now: () => clock,
    );
    recorder.start();
    addTearDown(recorder.stop);
    for (final int us in <int>[2000, 3000, 4000]) {
      clock = us;
      recorder.addDetection(0.1, frame: us, fps: 1, detections: 0);
      expect(recorder.covered.inMicroseconds, us < 4000 ? us - 1000 : 1100);
    }
    clock = 5000;
    recorder.stop();
    clock = 9000;
    expect(recorder.elapsed.inMicroseconds, 4000);
    expect(recorder.covered.inMicroseconds, 2100);
  });

  test('a full ring keeps the answers, and the longest frame of each second', () {
    int clock = 0;
    final ProfilingRecorder recorder = ProfilingRecorder(
      capacity: 2,
      now: () => clock,
    );
    recorder.start();
    addTearDown(recorder.stop);
    recorder.addAnswer(0, timeToFirstTokenMs: 1, tokens: 1, tokensPerSecond: 1);
    void build(int startUs, int durationUs) => recorder.add(
      ProfileSpan(
        ProfileStep.uiBuild,
        startUs: startUs,
        durationUs: durationUs,
      ),
    );
    // It was already running when the recording began, so it is no part of it.
    build(-500000, 700000);
    build(200000, 9);
    build(300000, 7);
    build(1100000, 3);
    recorder.add(_span(ProfileStep.publish, 8));
    build(1200000, 4);
    build(1300000, 2);
    clock = 2000000;
    expect(
      recorder.spans.map((s) => (s.step, s.durationUs)),
      <(ProfileStep, int)>[
        (ProfileStep.answer, 0),
        (ProfileStep.uiBuild, 4),
        (ProfileStep.uiBuild, 2),
      ],
    );
    expect(
      recorder
          .overTime(ProfileStep.uiBuild)
          .map((s) => (s.startUs, s.durationUs)),
      <(int, int)>[(200000, 9), (1100000, 3), (1200000, 4), (1300000, 2)],
    );
    expect(recorder.overTime(ProfileStep.raster), isEmpty);
    recorder
      ..stop()
      ..start();
    expect(recorder.spans, isEmpty);
    expect(recorder.overTime(ProfileStep.uiBuild), isEmpty);
  });

  test('a frame counts for the page that its build ended with', () {
    int clock = 0;
    final ProfilingRecorder recorder = ProfilingRecorder(now: () => clock)
      ..pageVisible(visible: true)
      ..start();
    addTearDown(recorder.stop);
    void switchAt(int us, {required bool visible}) {
      clock = us;
      recorder
        ..pageVisible(visible: visible)
        ..pageVisible(visible: visible);
    }

    // Each switch falls into a frame's build, which takes 3 ms.
    switchAt(21000, visible: false);
    switchAt(61000, visible: true);
    recorder.addFrames(<FrameTiming>[
      for (int i = 0; i < 9; i++) _frame(i, buildStartUs: i * 10000),
    ]);
    expect(
      recorder.overTime(ProfileStep.uiBuild).map((s) => s.args['frame']),
      <int>[2, 3, 4, 5],
    );
  });

  test('frames without a number get one, so that each late one counts', () {
    final ProfilingRecorder recorder = ProfilingRecorder(now: () => 0)..start();
    addTearDown(recorder.stop);
    recorder.addFrames(<FrameTiming>[
      _frame(-1, buildStartUs: 100),
      _frame(-1, buildStartUs: 20000),
    ]);
    expect(framesOverBudget(recorder.spans, 4000), 2);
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

  test('a camera frame\'s parts add up to its whole way', () {
    final CameraPipeline pipeline = CameraPipeline.of(<ProfileSpan>[
      ..._way(1),
      _span(ProfileStep.uiBuild, 5000, frame: 1),
    ])!;
    expect(
      pipeline.parts.map((part, stats) => MapEntry(part, stats.medianUs)),
      <CameraPart, int>{
        CameraPart.capture: 1000,
        CameraPart.texture: 1000,
        CameraPart.waiting: 3000,
        CameraPart.preprocess: 3000,
        CameraPart.model: 15000,
        CameraPart.postprocess: 2000,
        CameraPart.delivery: 2000,
      },
    );
    expect(pipeline.total.medianUs, 27000);
    expect(pipeline.typicalUs.values.reduce((a, b) => a + b), 27000);
  });

  test('a typical frame is the mean of those around the median', () {
    // 20 frames whose model runs take 10, 11, ... 29 ms, and one of a second.
    final CameraPipeline pipeline = CameraPipeline.of(<ProfileSpan>[
      for (int i = 0; i < 21; i++)
        for (final (ProfileStep step, int startUs, int durationUs)
            in <(ProfileStep, int, int)>[
              (ProfileStep.capture, 0, 1000),
              (ProfileStep.preprocess, 1000, 1000),
              (ProfileStep.model, 2000, i == 20 ? 1000000 : 10000 + i * 1000),
              (
                ProfileStep.postprocess,
                i == 20 ? 1002000 : 12000 + i * 1000,
                1000,
              ),
              (ProfileStep.detection, 0, i == 20 ? 1003000 : 13000 + i * 1000),
            ])
          ProfileSpan(
            step,
            startUs: i * 2000000 + startUs,
            durationUs: durationUs,
            args: <String, num>{'frame': i},
          ),
    ])!;
    expect(pipeline.typicalUs[CameraPart.model], 19500);
    expect(pipeline.typicalUs[CameraPart.capture], 1000);
    expect(pipeline.parts[CameraPart.model]!.maxUs, 1000000);
  });

  test('without a video texture the frame waits from its capture on', () {
    final CameraPipeline pipeline = CameraPipeline.of(_way(1, texture: false))!;
    expect(pipeline.parts.keys, isNot(contains(CameraPart.texture)));
    expect(pipeline.parts[CameraPart.waiting]!.medianUs, 4000);
    expect(pipeline.total.medianUs, 27000);
  });

  test('only frames measured on their whole way count', () {
    expect(CameraPipeline.of(const <ProfileSpan>[]), isNull);
    // The model skips frames it is too busy for; those end at the texture.
    expect(CameraPipeline.of(_way(1).sublist(1, 3)), isNull);
    // A second session starts at frame 1 again: its capture and the first one's model run are no way.
    final CameraPipeline pipeline = CameraPipeline.of(<ProfileSpan>[
      ..._way(1),
      ..._way(2),
      ..._way(2, startUs: 900000).sublist(1, 3),
    ])!;
    expect(pipeline.total.count, 2);
    expect(pipeline.total.maxUs, 27000);
  });

  test('a second camera session does not replace the first one\'s frames', () {
    final CameraPipeline both = CameraPipeline.of(<ProfileSpan>[
      ..._way(1),
      ..._way(1, startUs: 900000),
      // The second session's next result came, and its spans have not moved over yet.
      ..._way(2),
      ..._way(2, startUs: 1000000).sublist(0, 1),
    ])!;
    expect(both.total.count, 3);
    expect(both.total.maxUs, 27000);
  });

  test('the trace has a track per thread, and every step is on one', () {
    final Map<String, dynamic> trace = jsonDecode(
      chromeTrace(<ProfileSpan>[
        for (final ProfileStep step in ProfileStep.values) _span(step, 1),
      ]),
    ) as Map<String, dynamic>;
    final List<Map<String, dynamic>> events =
        (trace['traceEvents'] as List<dynamic>).cast<Map<String, dynamic>>();
    final Map<int, List<String>> steps = <int, List<String>>{
      for (final Map<String, dynamic> event in events)
        if (event['ph'] == 'M') event['tid'] as int: <String>[],
    };
    for (final Map<String, dynamic> event in events) {
      if (event['ph'] == 'X') {
        steps[event['tid']]!.add(event['name'] as String);
      }
    }
    expect(steps.values, <List<String>>[
      <String>['uiBuild'],
      <String>['raster'],
      <String>['capture', 'display'],
      <String>['readBack', 'preprocess', 'model', 'postprocess', 'publish'],
      <String>['detection'],
      <String>['answer'],
    ]);
  });

  test('the trace draws the load as counters and lists the threads', () {
    final Map<String, dynamic> trace = jsonDecode(
      chromeTrace(
        const <ProfileSpan>[],
        load: const <LoadSample>[
          LoadSample(
            atUs: 10.4,
            appCpu: 12.5,
            machineCpu: 40,
            appMemoryMib: 300,
            gpu: 75,
            gpuMemoryMib: 2048,
          ),
          LoadSample(atUs: 20, appCpu: 1, appMemoryMib: 301),
        ],
        threads: const <ThreadLoad>[
          ThreadLoad(name: 'worker', threads: 2, cpuMs: 900, coreShare: 90),
        ],
      ),
    ) as Map<String, dynamic>;
    final List<List<Object?>> counters = <List<Object?>>[
      for (final dynamic event in trace['traceEvents'] as List<dynamic>)
        if ((event as Map<String, dynamic>)['ph'] == 'C')
          <Object?>[event['name'], event['ts'], event['args']],
    ];
    expect(counters, <List<Object>>[
      <Object>[
        'CPU, percent of all cores',
        10,
        <String, num>{'app': 12.5, 'machine': 40},
      ],
      <Object>[
        'Memory, MiB',
        10,
        <String, num>{'app': 300, 'graphics card': 2048},
      ],
      <Object>[
        'Graphics card, percent',
        10,
        <String, num>{'all programs': 75},
      ],
      <Object>[
        'CPU, percent of all cores',
        20,
        <String, num>{'app': 1},
      ],
      <Object>[
        'Memory, MiB',
        20,
        <String, num>{'app': 301},
      ],
    ]);
    expect(
      (trace['otherData'] as Map<String, dynamic>)['cpu_time_by_thread_name'],
      <Map<String, Object>>[
        <String, Object>{
          'name': 'worker',
          'threads': 2,
          'cpu_ms': 900.0,
          'percent_of_a_core': 90.0,
        },
      ],
    );
  });

  test('steps of one track do not overlap, and a detection keeps its time', () {
    ProfileSpan span(ProfileStep step, int endUs, int durationUs) =>
        ProfileSpan(step, startUs: endUs - durationUs, durationUs: durationUs);
    final Map<String, dynamic> trace = jsonDecode(
      chromeTrace(<ProfileSpan>[
        // Three results waited for the busy app and arrive together.
        span(ProfileStep.detection, 1000000, 100000),
        span(ProfileStep.detection, 1000050, 80000),
        span(ProfileStep.detection, 1000100, 90000),
        span(ProfileStep.detection, 1200000, 50000),
        // A browser's coarse clock may give a step no length.
        span(ProfileStep.postprocess, 41000, 0),
        span(ProfileStep.model, 41000, 40000),
      ]),
    ) as Map<String, dynamic>;
    expect(
      <List<Object?>>[
        for (final dynamic event in trace['traceEvents'] as List<dynamic>)
          if ((event as Map<String, dynamic>)['ph'] == 'X')
            <Object?>[
              event['name'],
              event['ts'],
              event['dur'],
              (event['args'] as Map<String, dynamic>)['ms'],
            ],
      ],
      <List<Object?>>[
        <Object?>['model', 1000, 40000, null],
        <Object?>['postprocess', 41000, 0, null],
        <Object?>['detection', 900000, 100000, 100],
        <Object?>['detection', 1000000, 50, 80],
        <Object?>['detection', 1000050, 50, 90],
        <Object?>['detection', 1150000, 50000, 50],
      ],
    );
  });

  test('the trace times each span', () {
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
