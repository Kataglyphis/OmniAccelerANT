import 'dart:developer' show Timeline;

/// Microseconds on the clock that stamps FrameTiming: the engine takes its clock from Dart's Timeline.
int profilingNow() => Timeline.now;
