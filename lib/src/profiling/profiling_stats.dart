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
  const CameraPipeline._(this.parts, this.total);

  final Map<CameraPart, StepStats> parts;

  /// From the camera's sample to the result's arrival in the app.
  final StepStats total;

  /// Null when no frame was measured on its whole way, as with a release build of the Rust core.
  static CameraPipeline? of(Iterable<ProfileSpan> spans) {
    final Map<num, Map<ProfileStep, ProfileSpan>> frames =
        <num, Map<ProfileStep, ProfileSpan>>{};
    for (final ProfileSpan span in spans) {
      final num? frame = span.args['frame'];
      if (frame != null && _steps.contains(span.step)) {
        (frames[frame] ??= <ProfileStep, ProfileSpan>{})[span.step] = span;
      }
    }
    final Map<CameraPart, List<int>> times = <CameraPart, List<int>>{
      for (final CameraPart part in CameraPart.values) part: <int>[],
    };
    final List<int> totals = <int>[];
    for (final Map<ProfileStep, ProfileSpan> way in frames.values) {
      final Map<CameraPart, int>? parts = _partsOf(way);
      if (parts == null) continue;
      parts.forEach((CameraPart part, int us) => times[part]!.add(us));
      totals.add(parts.values.fold(0, (int sum, int us) => sum + us));
    }
    final StepStats? total = StepStats.of(totals);
    if (total == null) return null;
    return CameraPipeline._(<CameraPart, StepStats>{
      for (final MapEntry<CameraPart, List<int>> part in times.entries)
        if (StepStats.of(part.value) case final StepStats stats)
          part.key: stats,
    }, total);
  }

  static const Set<ProfileStep> _steps = <ProfileStep>{
    ProfileStep.capture,
    ProfileStep.display,
    ProfileStep.readBack,
    ProfileStep.preprocess,
    ProfileStep.model,
    ProfileStep.postprocess,
    ProfileStep.detection,
  };

  /// One frame's parts, or null when a step is missing or two overlap: a second camera session counts from 1 again.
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
