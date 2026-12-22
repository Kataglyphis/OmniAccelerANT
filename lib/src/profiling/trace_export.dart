import 'dart:convert';

import 'package:omni_accelerant/src/profiling/profiling_recorder.dart';

/// The literal a release binary must not hold; scripts/linux/check-no-profiling.sh reads it from this line.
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

/// Chrome Trace Event JSON, which ui.perfetto.dev and chrome://tracing open.
String chromeTrace(Iterable<ProfileSpan> spans) => jsonEncode(<String, Object>{
  'displayTimeUnit': 'ms',
  'otherData': <String, String>{'producer': profilingMarker},
  'traceEvents': <Map<String, Object>>[
    for (final (int i, (String name, _)) in _tracks.indexed)
      <String, Object>{
        'name': 'thread_name',
        'ph': 'M',
        'pid': 1,
        'tid': i + 1,
        'args': <String, String>{'name': name},
      },
    for (final ProfileSpan span in spans)
      <String, Object>{
        'name': span.step.name,
        'cat': 'omni',
        'ph': 'X',
        'pid': 1,
        'tid': _trackOf(span.step),
        'ts': span.startUs,
        'dur': span.durationUs,
        'args': span.args,
      },
  ],
});
