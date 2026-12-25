// Keeps integration_test/performance_test.dart's frame timings in out/perf/frontend.json for ANTfrastructure's bench-history.py (flutter-frame).
import 'dart:convert';
import 'dart:io';

import 'package:integration_test/integration_test_driver.dart';

// In test/, because Chrome serves a test no file outside it.
import '../test/support/median_timings.dart';

const JsonEncoder _json = JsonEncoder.withIndent('  ');

Future<void> main() => integrationDriver(
  responseDataCallback: (Map<String, dynamic>? data) async {
    if (data == null) {
      return;
    }
    var result = data;
    // CI repeats the measurement into this folder; frontend.json is then the median of the runs so far.
    final String? folder = Platform.environment['OMNI_PERF_RUNS'];
    if (folder != null) {
      final runs = Directory(folder)..createSync(recursive: true);
      final int earlier = runs.listSync().length;
      File('$folder/${earlier + 1}.json')
          .writeAsStringSync(_json.convert(data));
      result = medianTimings(<Map<String, dynamic>>[
        for (final file in runs.listSync().whereType<File>())
          jsonDecode(file.readAsStringSync()) as Map<String, dynamic>,
      ]);
    }
    final out = File('out/perf/frontend.json')..createSync(recursive: true);
    out.writeAsStringSync(_json.convert(result));
    stdout.writeln('frame timings: ${out.path}');
  },
);
