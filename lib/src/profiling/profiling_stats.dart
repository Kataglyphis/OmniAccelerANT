import 'dart:math' as math;

import 'package:omni_accelerant/src/profiling/profiling_recorder.dart';

/// One step's durations in a recording, in microseconds.
class StepStats {
  const StepStats._({
    required this.count,
    required this.medianUs,
    required this.p90Us,
    required this.p99Us,
    required this.maxUs,
    required this.totalUs,
  });

  /// Nearest-rank percentiles; null when nothing was measured.
  static StepStats? of(Iterable<int> durationsUs) {
    final List<int> sorted = durationsUs.toList()..sort();
    if (sorted.isEmpty) return null;
    int rank(int percent) => sorted[(sorted.length * percent + 99) ~/ 100 - 1];
    return StepStats._(
      count: sorted.length,
      medianUs: rank(50),
      p90Us: rank(90),
      p99Us: rank(99),
      maxUs: sorted.last,
      totalUs: sorted.fold(0, (int sum, int us) => sum + us),
    );
  }

  final int count;
  final int medianUs;
  final int p90Us;
  final int p99Us;
  final int maxUs;
  final int totalUs;
}

/// The frames whose build or raster took longer than [budgetUs]; a frame counts once.
int framesOverBudget(Iterable<ProfileSpan> spans, int budgetUs) => <num?>{
  for (final ProfileSpan span in spans)
    if ((span.step == ProfileStep.uiBuild || span.step == ProfileStep.raster) &&
        span.durationUs > budgetUs)
      span.args['frame'],
}.length;

/// A part of the time from the camera's picture to its result in the app, in the order a frame passes them.
enum CameraPart {
  capture,

  /// The copy into the video texture; the model gets the frame only after it.
  texture,
  waiting,
  readBack,
  preprocess,
  model,
  postprocess,

  /// From the model's result to its arrival in the app.
  delivery,
}

/// Where the time of the camera frames that reached the app went. Each part starts where the one before it ended, so
/// together they are the whole way.
class CameraPipeline {
  const CameraPipeline._(this.parts, this.total, this.typicalUs);

  final Map<CameraPart, StepStats> parts;

  /// From the camera's sample to the result's arrival in the app.
  final StepStats total;

  /// Each part's mean over the tenth of the frames around the median [total]. Unlike the medians of [parts], these add
  /// up to the way of such a frame.
  final Map<CameraPart, double> typicalUs;

  /// Null when no frame was measured on its whole way, as with a release build of the Rust core.
  static CameraPipeline? of(Iterable<ProfileSpan> spans) {
    // One way per capture, as every start of the camera numbers its frames from the beginning again.
    final Map<num?, List<Map<ProfileStep, ProfileSpan>>> captured =
        <num?, List<Map<ProfileStep, ProfileSpan>>>{};
    for (final ProfileSpan span in spans) {
      if (span.step != ProfileStep.capture) continue;
      (captured[span.args['frame']] ??= <Map<ProfileStep, ProfileSpan>>[]).add(
        <ProfileStep, ProfileSpan>{ProfileStep.capture: span},
      );
    }
    for (final ProfileSpan span in spans) {
      if (!_steps.contains(span.step)) continue;
      captured[span.args['frame']]
          ?.where((way) => way[ProfileStep.capture]!.startUs < span.endUs)
          .lastOrNull
          ?.putIfAbsent(span.step, () => span);
    }
    final List<Map<CameraPart, int>> ways = <Map<CameraPart, int>>[
      for (final Map<ProfileStep, ProfileSpan> way in captured.values.expand(
        (List<Map<ProfileStep, ProfileSpan>> ways) => ways,
      ))
        ?_partsOf(way),
    ]..sort((a, b) => _sum(a).compareTo(_sum(b)));
    final StepStats? total = StepStats.of(ways.map(_sum));
    if (total == null) return null;
    final int around = math.max(1, ways.length ~/ 10);
    final List<Map<CameraPart, int>> typical = ways.sublist(
      (ways.length - around) ~/ 2,
      (ways.length + around) ~/ 2,
    );
    final Map<CameraPart, StepStats> parts = <CameraPart, StepStats>{
      for (final CameraPart part in CameraPart.values)
        if (StepStats.of(ways.map((way) => way[part]).nonNulls)
            case final StepStats stats)
          part: stats,
    };
    return CameraPipeline._(parts, total, <CameraPart, double>{
      for (final CameraPart part in parts.keys)
        part:
            typical.fold(0, (int sum, way) => sum + (way[part] ?? 0)) /
            typical.length,
    });
  }

  static int _sum(Map<CameraPart, int> parts) =>
      parts.values.fold(0, (int sum, int us) => sum + us);

  static const Set<ProfileStep> _steps = <ProfileStep>{
    ProfileStep.capture,
    ProfileStep.display,
    ProfileStep.readBack,
    ProfileStep.preprocess,
    ProfileStep.model,
    ProfileStep.postprocess,
    ProfileStep.detection,
  };

  /// One frame's parts, or null when a step is missing or two overlap.
  static Map<CameraPart, int>? _partsOf(Map<ProfileStep, ProfileSpan> way) {
    final ProfileSpan? capture = way[ProfileStep.capture];
    final ProfileSpan? display = way[ProfileStep.display];
    final ProfileSpan? readBack = way[ProfileStep.readBack];
    final ProfileSpan? preprocess = way[ProfileStep.preprocess];
    final ProfileSpan? model = way[ProfileStep.model];
    final ProfileSpan? postprocess = way[ProfileStep.postprocess];
    final ProfileSpan? arrival = way[ProfileStep.detection];
    if (capture == null ||
        preprocess == null ||
        model == null ||
        postprocess == null ||
        arrival == null) {
      return null;
    }
    final Map<CameraPart, int> parts = <CameraPart, int>{
      CameraPart.capture: capture.durationUs,
      if (display != null) CameraPart.texture: display.endUs - capture.endUs,
      CameraPart.waiting:
          (readBack ?? preprocess).startUs - (display ?? capture).endUs,
      if (readBack != null)
        CameraPart.readBack: preprocess.startUs - readBack.startUs,
      CameraPart.preprocess: preprocess.durationUs,
      CameraPart.model: model.endUs - preprocess.endUs,
      CameraPart.postprocess: postprocess.endUs - model.endUs,
      CameraPart.delivery: arrival.endUs - postprocess.endUs,
    };
    return parts.values.any((int us) => us < 0) ? null : parts;
  }
}
