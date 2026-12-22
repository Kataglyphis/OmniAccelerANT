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
