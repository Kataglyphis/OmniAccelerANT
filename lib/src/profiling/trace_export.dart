import 'dart:convert';
import 'dart:math' show max;

import 'package:omni_accelerant/src/profiling/profiling_recorder.dart';
import 'package:omni_accelerant/src/rust/api/profiling.dart'
    show LoadSample, ThreadLoad;

/// The literal a release binary must not hold; check-no-profiling.sh and Test-NoProfiling.ps1 read it from this line.
const String profilingMarker = 'omni-profiling-trace-v1';

/// The trace's tracks in order, one per thread, as the steps of one thread never overlap.
const List<(String, Set<ProfileStep>)> _tracks = <(String, Set<ProfileStep>)>[
  ('UI thread: frame build', <ProfileStep>{ProfileStep.uiBuild}),
  ('Raster thread: frame raster', <ProfileStep>{ProfileStep.raster}),
  (
    'Camera thread: copy the picture, then into the video texture',
    <ProfileStep>{ProfileStep.capture, ProfileStep.display},
  ),
  (
    'Model thread: prepare, run, read the output, hand over',
    <ProfileStep>{
      ProfileStep.readBack,
      ProfileStep.preprocess,
      ProfileStep.model,
      ProfileStep.postprocess,
      ProfileStep.publish,
    },
  ),
  (
    'Detection as the app gets it, placed at its arrival',
    <ProfileStep>{ProfileStep.detection},
  ),
  ('Language model: answer', <ProfileStep>{ProfileStep.answer}),
];

int _trackOf(ProfileStep step) =>
    1 +
    _tracks.indexWhere(
      ((String, Set<ProfileStep>) track) => track.$2.contains(step),
    );

/// A counter at one moment, which the viewer draws as a line for each of [values].
Map<String, Object> _counter(
  String name,
  double atUs,
  Map<String, double> values,
) => <String, Object>{
  'name': name,
  'ph': 'C',
  'pid': 1,
  'ts': atUs.round(),
  'args': values,
};

/// Each span on its thread's track. A viewer drops slices that overlap in part, and a detection is only placed by its
/// arrival; one that would begin before the one ahead of it ended begins at that end.
Iterable<Map<String, Object>> _slices(Iterable<ProfileSpan> spans) sync* {
  final Map<int, int> ends = <int, int>{};
  for (final ProfileSpan span
      in spans.toList()..sort((a, b) => a.startUs.compareTo(b.startUs))) {
    final int track = _trackOf(span.step);
    final int taken = ends[track] ?? span.startUs;
    final int startUs = span.endUs > taken
        ? max(span.startUs, taken)
        : span.startUs;
    ends[track] = max(taken, span.endUs);
    yield <String, Object>{
      'name': span.step.name,
      'cat': 'omni',
      'ph': 'X',
      'pid': 1,
      'tid': track,
      'ts': startUs,
      'dur': span.endUs - startUs,
      'args': span.args,
    };
  }
}

/// Chrome Trace Event JSON, which ui.perfetto.dev and chrome://tracing open.
String chromeTrace(
  Iterable<ProfileSpan> spans, {
  Iterable<LoadSample> load = const <LoadSample>[],
  Iterable<ThreadLoad> threads = const <ThreadLoad>[],
}) => jsonEncode(<String, Object>{
  'displayTimeUnit': 'ms',
  'otherData': <String, Object>{
    'producer': profilingMarker,
    if (threads.isNotEmpty)
      'cpu_time_by_thread_name': <Map<String, Object>>[
        for (final ThreadLoad thread in threads)
          <String, Object>{
            'name': thread.name,
            'threads': thread.threads,
            'cpu_ms': thread.cpuMs,
            'percent_of_a_core': thread.coreShare,
          },
      ],
  },
  'traceEvents': <Map<String, Object>>[
    for (final (int i, (String name, _)) in _tracks.indexed)
      <String, Object>{
        'name': 'thread_name',
        'ph': 'M',
        'pid': 1,
        'tid': i + 1,
        'args': <String, String>{'name': name},
      },
    ..._slices(spans),
    for (final LoadSample sample in load) ...<Map<String, Object>>[
      _counter('CPU, percent of all cores', sample.atUs, <String, double>{
        'app': sample.appCpu,
        'machine': ?sample.machineCpu,
      }),
      _counter('Memory, MiB', sample.atUs, <String, double>{
        'app': sample.appMemoryMib,
        'graphics card': ?sample.gpuMemoryMib,
      }),
      if (sample.gpu case final double gpu)
        _counter('Graphics card, percent', sample.atUs, <String, double>{
          'all programs': gpu,
        }),
    ],
  ],
});
