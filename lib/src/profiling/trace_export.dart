import 'dart:convert';

import 'package:omni_accelerant/src/profiling/profiling_recorder.dart';

/// The literal a release binary must not hold; scripts/linux/check-no-profiling.sh reads it from this line.
const String profilingMarker = 'omni-profiling-trace-v1';

const Map<ProfileStep, String> _tracks = <ProfileStep, String>{
  ProfileStep.uiBuild: 'UI thread: frame build',
  ProfileStep.raster: 'Raster thread: frame raster',
  ProfileStep.detection: 'Camera: model inference, placed at its arrival',
  ProfileStep.answer: 'Language model: answer',
};

/// Chrome Trace Event JSON, which ui.perfetto.dev and chrome://tracing open: one track per step.
String chromeTrace(Iterable<ProfileSpan> spans) => jsonEncode(<String, Object>{
  'displayTimeUnit': 'ms',
  'otherData': <String, String>{'producer': profilingMarker},
  'traceEvents': <Map<String, Object>>[
    for (final ProfileStep step in ProfileStep.values)
      <String, Object>{
        'name': 'thread_name',
        'ph': 'M',
        'pid': 1,
        'tid': step.index + 1,
        'args': <String, String>{'name': _tracks[step]!},
      },
    for (final ProfileSpan span in spans)
      <String, Object>{
        'name': span.step.name,
        'cat': 'omni',
        'ph': 'X',
        'pid': 1,
        'tid': span.step.index + 1,
        'ts': span.startUs,
        'dur': span.durationUs,
        'args': span.args,
      },
  ],
});
