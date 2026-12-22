import 'package:flutter_test/flutter_test.dart';
import 'package:omni_accelerant/src/profiling/profiling_recorder.dart';
import 'package:omni_accelerant/src/profiling/rust_probes.dart';
import 'package:omni_accelerant/src/rust/api/profiling.dart' as rust;

/// The core as the app calls it: its own clock, and spans to drain while it records.
class _Core {
  _Core({this.marker = 'on'});

  final String marker;
  double clock = 0;
  final List<bool> recordings = <bool>[];
  final List<rust.StageSpan> pending = <rust.StageSpan>[];
  final List<rust.LoadSample> pendingLoad = <rust.LoadSample>[];
  List<rust.ThreadLoad> threads = <rust.ThreadLoad>[];

  void measure(
    rust.PipelineStage stage,
    double startUs, {
    double durationUs = 10,
    int frame = 1,
  }) => pending.add(
    rust.StageSpan(
      stage: stage,
      startUs: startUs,
      durationUs: durationUs,
      frame: frame,
    ),
  );

  ProbeApi get api => (
    marker: () => marker,
    setRecording: ({required bool recording}) => recordings.add(recording),
    clockUs: () => clock,
    drain: () {
      final List<rust.StageSpan> spans = pending.toList();
      pending.clear();
      return spans;
    },
    drainLoad: () {
      final List<rust.LoadSample> load = pendingLoad.toList();
      pendingLoad.clear();
      return load;
    },
    threads: () => threads,
  );
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('the core\'s spans move over while recording, the last at stop', (
    WidgetTester tester,
  ) async {
    final _Core core = _Core()..clock = 400;
    final ProfilingRecorder recorder = ProfilingRecorder(
      now: () => 10000,
      sources: <ProfilingSource>[RustProbes(api: core.api)],
    );
    addTearDown(recorder.stop);
    recorder.start();
    expect(core.recordings, <bool>[true]);

    core.measure(rust.PipelineStage.model, 500.4, durationUs: 7000.6, frame: 3);
    await tester.pump(const Duration(milliseconds: 499));
    expect(recorder.spans, isEmpty);
    await tester.pump(const Duration(milliseconds: 1));
    final ProfileSpan span = recorder.spans.single;
    expect(
      (span.step, span.startUs, span.durationUs, span.args['frame']),
      (ProfileStep.model, 10100, 7001, 3),
      reason: 'the core\'s 400 are the recorder\'s 10000',
    );

    core.measure(rust.PipelineStage.publish, 600);
    recorder.stop();
    expect(recorder.spans.last.step, ProfileStep.publish);
    expect(core.recordings, <bool>[true, false]);
    core.measure(rust.PipelineStage.publish, 700);
    await tester.pump(const Duration(seconds: 1));
    expect(recorder.spans, hasLength(2));
  });

  test('load samples move onto the recorder\'s clock, with the threads', () {
    final _Core core = _Core()..clock = 400;
    final ProfilingRecorder recorder = ProfilingRecorder(
      now: () => 10000,
      sources: <ProfilingSource>[RustProbes(api: core.api)],
    )..start();
    core
      ..pendingLoad.add(
        const rust.LoadSample(
          atUs: 1500,
          appCpu: 12.5,
          machineCpu: 40,
          appMemoryMib: 300,
          gpu: 75,
          gpuMemoryMib: 2048,
        ),
      )
      ..threads = <rust.ThreadLoad>[
        const rust.ThreadLoad(
          name: 'worker',
          threads: 2,
          cpuMs: 900,
          coreShare: 90,
        ),
      ];
    recorder.stop();
    expect(
      recorder.load.single,
      const rust.LoadSample(
        atUs: 11100,
        appCpu: 12.5,
        machineCpu: 40,
        appMemoryMib: 300,
        gpu: 75,
        gpuMemoryMib: 2048,
      ),
    );
    expect(recorder.threads.single.name, 'worker');

    recorder.start();
    expect(recorder.load, isEmpty, reason: 'a new recording starts empty');
    expect(recorder.threads, isEmpty);
    recorder.stop();
    recorder.addLoad(core.pendingLoad, core.threads);
    expect(recorder.threads, isEmpty, reason: 'nothing records any more');
  });

  test('every stage has a step of its own', () {
    final _Core core = _Core();
    final ProfilingRecorder recorder = ProfilingRecorder(
      now: () => 0,
      sources: <ProfilingSource>[RustProbes(api: core.api)],
    )..start();
    for (final rust.PipelineStage stage in rust.PipelineStage.values) {
      core.measure(stage, 0);
    }
    recorder.stop();
    expect(recorder.spans.map((s) => s.step.name), <String>[
      for (final rust.PipelineStage stage in rust.PipelineStage.values)
        stage.name,
    ]);
  });

  test('a core without probes is left alone', () {
    final _Core core = _Core(marker: '')
      ..measure(rust.PipelineStage.capture, 0);
    final ProfilingRecorder recorder = ProfilingRecorder(
      now: () => 0,
      sources: <ProfilingSource>[RustProbes(api: core.api)],
    );
    recorder
      ..start()
      ..stop();
    expect(core.recordings, isEmpty);
    expect(recorder.spans, isEmpty);
  });

  test('the app\'s recorder runs without the Rust library', () {
    ProfilingRecorder.instance
      ..start()
      ..stop();
    expect(ProfilingRecorder.instance.spans, isEmpty);
  });
}
