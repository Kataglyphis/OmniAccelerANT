// Keeps integration_test/performance_test.dart's frame timings in out/perf/frontend.json for ANTfrastructure's bench-history.py (flutter-frame).
import 'dart:io';

import 'package:anthology_test_support/performance_driver.dart';

// CI repeats the measurement into the folder OMNI_PERF_RUNS; the file is then the median of the runs so far.
Future<void> main() =>
    performanceDriver(runs: Platform.environment['OMNI_PERF_RUNS']);
