// It imports test_driver/, which `flutter test --platform chrome` does not serve.
@TestOn('vm')
library;

import 'package:flutter_test/flutter_test.dart';

import '../test_driver/median_timings.dart';

Map<String, dynamic> _run(num average, int frames) => <String, dynamic>{
  'start': <String, dynamic>{
    'average_frame_build_time_millis': average,
    'frame_count': frames,
    'frame_build_times': <int>[average.round()],
  },
};

void main() {
  // The three starts CI measured of commit 6933f3a on 2026-12-23; the last one alone failed the nightly run.
  test('one odd start does not decide the result', () {
    final result = medianTimings(<Map<String, dynamic>>[
      _run(44.3, 3),
      _run(5.8, 4),
      _run(10.6, 4),
    ]);
    expect(result['start'], <String, dynamic>{
      'average_frame_build_time_millis': 10.6,
      'frame_count': 4,
      'frame_build_times': <int>[44],
    });
  });

  test('a start that is slow most of the time stays slow', () {
    final result = medianTimings(<Map<String, dynamic>>[
      _run(5.8, 4),
      _run(44.3, 4),
      _run(40.1, 4),
    ]);
    expect((result['start'] as Map)['average_frame_build_time_millis'], 40.1);
  });

  test('one run is its own median, two meet in the middle', () {
    expect(medianTimings(<Map<String, dynamic>>[_run(7, 4)]), _run(7, 4));
    final two = medianTimings(<Map<String, dynamic>>[_run(4, 4), _run(8, 4)]);
    expect((two['start'] as Map)['average_frame_build_time_millis'], 6);
  });
}
