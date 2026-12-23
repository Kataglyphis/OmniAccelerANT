import 'dart:math' as math;

import 'package:omni_accelerant/src/profiling/profiling_recorder.dart';
import 'package:omni_accelerant/src/profiling/profiling_stats.dart';
import 'package:omni_accelerant/src/rust/api/profiling.dart'
    show LoadSample, ThreadLoad;

/// A value at a moment, in seconds since the recording began.
typedef TimedValue = ({double at, double value});

/// What a recording holds, sorted and counted once for all parts of the page.
class ProfilingFigures {
  ProfilingFigures(this._recorder)
    : load = _recorder.load,
      threads = _recorder.threads,
      _elapsedUs = math.max(1, _recorder.elapsed.inMicroseconds),
      _coveredUs = math.max(1, _recorder.covered.inMicroseconds) {
    for (final ProfileSpan span in _recorder.spans) {
      spans[span.step]!.add(span);
    }
  }

  final ProfilingRecorder _recorder;

  /// Every step's spans, oldest first; an empty list for a step that nothing measured.
  final Map<ProfileStep, List<ProfileSpan>> spans =
      <ProfileStep, List<ProfileSpan>>{
        for (final ProfileStep step in ProfileStep.values)
          step: <ProfileSpan>[],
      };
  final List<LoadSample> load;

  /// The busiest first.
  final List<ThreadLoad> threads;

  /// How long the recording is, and how much of it [spans] covers.
  final int _elapsedUs;
  final int _coveredUs;

  /// How long the charts' time axis is; a recording that has only just begun still needs one.
  double get seconds => math.max(1, _elapsedUs / 1e6);

  /// The measured steps, the one that ran for the largest share of the time first.
  late final Map<ProfileStep, StepStats> steps = Map.fromEntries(
    <MapEntry<ProfileStep, StepStats>>[
      for (final ProfileStep step in ProfileStep.values)
        if (StepStats.of(_ranUs(step)) case final StepStats stats)
          MapEntry<ProfileStep, StepStats>(step, stats),
    ]..sort((a, b) => _share(b.key, b.value).compareTo(_share(a.key, a.value))),
  );

  /// In percent, for how much of the recorded time [step] ran.
  double shareOf(ProfileStep step) => _share(step, steps[step]!);

  double _share(ProfileStep step, StepStats stats) =>
      100 * stats.totalUs / _lengthUs(step);

  /// How much of the recording the spans of [step] cover; only the answers are all kept.
  int _lengthUs(ProfileStep step) =>
      step == ProfileStep.answer ? _elapsedUs : _coveredUs;

  /// How long each run of [step] took within that stretch, as one may have begun before it.
  Iterable<int> _ranUs(ProfileStep step) {
    final int fromUs = _recorder.startedUs + _elapsedUs - _lengthUs(step);
    return spans[step]!
        .where((ProfileSpan span) => span.endUs >= fromUs)
        .map((ProfileSpan span) => span.endUs - math.max(span.startUs, fromUs));
  }

  late final CameraPipeline? pipeline = CameraPipeline.of(
    spans.values.expand((List<ProfileSpan> step) => step),
  );

  /// When the language model answered, from the question to the last token, as far as the recording holds it.
  late final List<(double, double)> answers = <(double, double)>[
    for (final ProfileSpan answer in spans[ProfileStep.answer]!)
      if (answer.endUs > _recorder.startedUs)
        (math.max(0, _secondsAt(answer.startUs)), _secondsAt(answer.endUs)),
  ];

  /// How many camera frames the model could choose from; what came after it took its last one may still get its turn.
  late final int offered = () {
    final int lastUs = spans[ProfileStep.preprocess]!.lastOrNull?.startUs ?? 0;
    return spans[ProfileStep.capture]!
        .where((ProfileSpan capture) => capture.endUs <= lastUs)
        .length;
  }();

  /// How many of them it left out because it was busy.
  int get skipped =>
      math.max(0, offered - spans[ProfileStep.preprocess]!.length);

  /// How long [step] took over the whole recording, in milliseconds at the moment each run began.
  List<TimedValue> overTime(ProfileStep step) => <TimedValue>[
    for (final ProfileSpan span in _recorder.overTime(step))
      (at: _secondsAt(span.startUs), value: span.durationUs / 1000),
  ];

  /// One figure of the load samples; empty where the system does not tell it.
  List<TimedValue> loadOf(double? Function(LoadSample sample) figure) =>
      <TimedValue>[
        for (final LoadSample sample in load)
          if (figure(sample) case final double value)
            (at: _secondsAt(sample.atUs), value: value),
      ];

  double _secondsAt(num us) => (us - _recorder.startedUs) / 1e6;
}
