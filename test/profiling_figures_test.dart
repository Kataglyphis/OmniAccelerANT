import 'package:anthology/Widgets/Figures/line_chart_painter.dart'
    show TimedValue;
import 'package:flutter_test/flutter_test.dart';
import 'package:omni_accelerant/src/profiling/profiling_figures.dart';
import 'package:omni_accelerant/src/profiling/profiling_recorder.dart';
import 'package:omni_accelerant/src/rust/api/profiling.dart'
    show LoadSample, ThreadLoad;

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  ProfileSpan span(ProfileStep step, int startUs, int durationUs) =>
      ProfileSpan(step, startUs: startUs, durationUs: durationUs);

  test('the step with the largest share of the time comes first', () {
    int clock = 1000000;
    final ProfilingRecorder recorder = ProfilingRecorder(now: () => clock)
      ..start();
    addTearDown(recorder.stop);
    recorder
      ..add(span(ProfileStep.uiBuild, 1000000, 100000))
      ..add(span(ProfileStep.uiBuild, 2000000, 100000))
      ..add(span(ProfileStep.model, 2500000, 1000000));
    clock = 5000000;
    final ProfilingFigures figures = ProfilingFigures(recorder);
    expect(figures.steps.keys, <ProfileStep>[
      ProfileStep.model,
      ProfileStep.uiBuild,
    ]);
    expect(figures.shareOf(ProfileStep.model), 25);
    expect(figures.shareOf(ProfileStep.uiBuild), 5);
    expect(figures.overTime(ProfileStep.uiBuild), <TimedValue>[
      (at: 0, value: 100),
      (at: 1, value: 100),
    ]);
    expect(figures.pipeline, isNull);
  });

  test('a short recording has true shares, though its axis is longer', () {
    int clock = 0;
    final ProfilingRecorder recorder = ProfilingRecorder(now: () => clock)
      ..start();
    addTearDown(recorder.stop);
    recorder.add(span(ProfileStep.model, 0, 50000));
    clock = 200000;
    final ProfilingFigures figures = ProfilingFigures(recorder);
    expect(figures.seconds, 1);
    expect(figures.shareOf(ProfileStep.model), 25);
  });

  test('an answer counts only as far as the recording holds it', () {
    int clock = 60000000;
    final ProfilingRecorder recorder = ProfilingRecorder(now: () => clock)
      ..start();
    addTearDown(recorder.stop);
    void answer(int sentUs, int doneUs) {
      clock = doneUs;
      recorder.addAnswer(
        sentUs,
        timeToFirstTokenMs: 1,
        tokens: 1,
        tokensPerSecond: 1,
      );
    }

    // The question came 40 s before the recording, its answer 5 s into it.
    answer(20000000, 65000000);
    answer(67000000, 68000000);
    clock = 70000000;
    final ProfilingFigures figures = ProfilingFigures(recorder);
    expect(figures.answers, <(double, double)>[(0, 5), (7, 8)]);
    expect(figures.shareOf(ProfileStep.answer), 60);
    expect(
      figures.steps[ProfileStep.answer]!.totalUs,
      6000000,
      reason: 'the total and the share tell of the same stretch',
    );
  });

  test('the model leaves out only what came while it could have taken it', () {
    final ProfilingRecorder recorder = ProfilingRecorder(now: () => 0)..start();
    addTearDown(recorder.stop);
    void frame(int atUs) => recorder.add(span(ProfileStep.capture, atUs, 1000));
    // It was already taken when the recording began, so it is no part of it.
    frame(-300000);
    frame(0);
    frame(500000);
    expect(ProfilingFigures(recorder).offered, 0);
    expect(ProfilingFigures(recorder).skipped, 0);
    recorder.add(span(ProfileStep.preprocess, 2000, 3000));
    expect(ProfilingFigures(recorder).skipped, 0);
    frame(510000);
    recorder.add(span(ProfileStep.preprocess, 520000, 3000));
    final ProfilingFigures figures = ProfilingFigures(recorder);
    expect((figures.skipped, figures.offered), (1, 3));
  });

  test('a long recording: the steps cover its end, the answers all of it', () {
    int clock = 0;
    final ProfilingRecorder recorder = ProfilingRecorder(
      capacity: 1,
      now: () => clock,
    )..start();
    addTearDown(recorder.stop);
    clock = 2000000;
    recorder
      ..addAnswer(1000000, timeToFirstTokenMs: 1, tokens: 1, tokensPerSecond: 1)
      ..add(span(ProfileStep.uiBuild, 1000000, 4000))
      ..add(span(ProfileStep.uiBuild, 6000000, 1000000));
    clock = 10000000;
    final ProfilingFigures figures = ProfilingFigures(recorder);
    expect(figures.seconds, 10);
    expect(figures.shareOf(ProfileStep.uiBuild), 25, reason: '1 s of 4');
    expect(figures.shareOf(ProfileStep.answer), 10, reason: '1 s of 10');
    expect(
      figures.steps.keys.first,
      ProfileStep.uiBuild,
      reason: 'the same time altogether, but in a shorter stretch',
    );
    expect(figures.answers, <(double, double)>[(1, 2)]);
    expect(figures.overTime(ProfileStep.uiBuild), <TimedValue>[
      (at: 1, value: 4),
      (at: 6, value: 1000),
    ]);
  });

  test('no step ran for longer than the stretch its share is told of', () {
    int clock = 0;
    final ProfilingRecorder recorder = ProfilingRecorder(
      capacity: 2,
      now: () => clock,
    )..start();
    addTearDown(recorder.stop);
    clock = 4500000;
    recorder
      ..add(span(ProfileStep.uiBuild, 1000000, 1000))
      ..add(span(ProfileStep.uiBuild, 4000000, 1000))
      ..addDetection(1000, frame: 1, fps: 1, detections: 0);
    clock = 5000000;
    expect(recorder.covered, const Duration(seconds: 1));
    expect(
      ProfilingFigures(recorder).shareOf(ProfileStep.detection),
      50,
      reason: 'half of it ran before the oldest step that is left',
    );
  });

  test('a figure that no sample has gives no line', () {
    final ProfilingRecorder recorder = ProfilingRecorder(now: () => 0)..start();
    addTearDown(recorder.stop);
    recorder.addLoad(const <LoadSample>[
      LoadSample(atUs: 0, appCpu: 1, appMemoryMib: 1),
      LoadSample(atUs: 1000000, appCpu: 2, appMemoryMib: 1, gpu: 7),
    ], const <ThreadLoad>[]);
    final ProfilingFigures figures = ProfilingFigures(recorder);
    expect(figures.seconds, 1, reason: 'an axis needs some length');
    expect(figures.loadOf((s) => s.machineCpu), isEmpty);
    expect(figures.loadOf((s) => s.gpu), <TimedValue>[(at: 1, value: 7)]);
    expect(figures.loadOf((s) => s.appCpu), hasLength(2));
  });
}
