/// One result out of several [runs] of the same measurement: each number is the median of the runs that have it, anything
/// else, such as the list of single frames, the first run's.
Map<String, dynamic> medianTimings(List<Map<String, dynamic>> runs) =>
    <String, dynamic>{
      for (final String key in <String>{for (final run in runs) ...run.keys})
        key: _median(<Object?>[
          for (final run in runs)
            if (run.containsKey(key)) run[key],
        ]),
    };

Object? _median(List<Object?> values) {
  if (values.every((value) => value is Map<String, dynamic>)) {
    return medianTimings(values.cast<Map<String, dynamic>>());
  }
  if (!values.every((value) => value is num)) return values.first;
  final List<num> sorted = values.cast<num>().toList()..sort();
  final int middle = sorted.length ~/ 2;
  return sorted.length.isOdd
      ? sorted[middle]
      : (sorted[middle - 1] + sorted[middle]) / 2;
}
