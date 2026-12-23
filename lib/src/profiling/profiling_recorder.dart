import 'dart:collection';
import 'dart:ui' show FramePhase, FrameTiming;

import 'package:flutter/foundation.dart';
import 'package:flutter/scheduler.dart';
import 'package:omni_accelerant/src/profiling/profiling_clock.dart'
    if (dart.library.js_interop) 'package:omni_accelerant/src/profiling/profiling_clock_web.dart';
import 'package:omni_accelerant/src/profiling/rust_probes.dart';
import 'package:omni_accelerant/src/rust/api/profiling.dart'
    show LoadSample, ThreadLoad;

/// Whether this build measures itself: every build but release, whose tree shaking drops what only this guards.
const bool profilingAvailable = !kReleaseMode;

/// What a span measured; each is a row of the page's table. The camera steps from [capture] to [publish] come from the
/// Rust core's probes or from the browser's worker.
enum ProfileStep {
  uiBuild,
  raster,

  /// The camera's sample copied into a frame.
  capture,

  /// That frame copied into the video texture, on the same thread.
  display,

  /// A browser's picture read back as pixels, which its graphics card may hold.
  readBack,

  /// The frame resized and normalised into the model's input.
  preprocess,
  model,

  /// The model's output decoded and filtered.
  postprocess,

  /// The result handed to the history, the agent's hook and the app.
  publish,

  /// The three model steps together, as the core reports them with each result; placed at its arrival.
  detection,
  answer,
}

/// One measured step on [profilingNow]'s clock, which FrameTiming shares.
@immutable
class ProfileSpan {
  const ProfileSpan(
    this.step, {
    required this.startUs,
    required this.durationUs,
    this.args = const <String, num>{},
  });

  final ProfileStep step;
  final int startUs;
  final int durationUs;

  /// Figures that belong to the span, such as a frame number or tokens per second.
  final Map<String, num> args;

  int get endUs => startUs + durationUs;
}

/// Another part of the app that measures while a recording runs, such as the Rust core.
abstract interface class ProfilingSource {
  void start(ProfilingRecorder recorder);

  /// Hands over what it still holds; the recorder keeps recording until every source has stopped.
  void stop(ProfilingRecorder recorder);
}

/// Keeps the newest spans of a recording. Off until [start], so nothing is measured that nobody asked for.
class ProfilingRecorder {
  ProfilingRecorder({
    this.capacity = 60000,
    this.now = profilingNow,
    this.sources = const <ProfilingSource>[],
  });

  /// The app's recorder: one recording runs across the pages it measures.
  static final ProfilingRecorder instance = ProfilingRecorder(
    sources: <ProfilingSource>[RustProbes()],
  );

  final int capacity;

  /// Microseconds on the clock that stamps FrameTiming.
  final int Function() now;
  final List<ProfilingSource> sources;

  final ListQueue<ProfileSpan> _spans = ListQueue<ProfileSpan>();
  final List<LoadSample> _load = <LoadSample>[];
  List<ThreadLoad> _threads = const <ThreadLoad>[];
  bool _recording = false;
  int _startedUs = 0;
  int _stoppedUs = 0;
  bool _dropped = false;

  bool get recording => _recording;

  /// How long the running or the last recording has lasted.
  Duration get elapsed => Duration(microseconds: _endUs - _startedUs);

  /// Whether the oldest spans have made room for newer ones.
  bool get dropped => _dropped;

  /// How much of [elapsed] the [spans] cover: only its end, once some are [dropped].
  Duration get covered => _dropped
      ? Duration(microseconds: _endUs - _spans.first.startUs)
      : elapsed;

  int get _endUs => _recording ? now() : _stoppedUs;

  List<ProfileSpan> get spans => List<ProfileSpan>.unmodifiable(_spans);

  /// What the app and the machine used, a sample a second; empty without the Rust core's probes.
  List<LoadSample> get load => List<LoadSample>.unmodifiable(_load);

  /// The CPU time of the app's threads up to the last of [load], the busiest first.
  List<ThreadLoad> get threads => _threads;

  void start() {
    if (_recording) return;
    _spans.clear();
    _dropped = false;
    _load.clear();
    _threads = const <ThreadLoad>[];
    _startedUs = now();
    _recording = true;
    SchedulerBinding.instance.addTimingsCallback(addFrames);
    for (final ProfilingSource source in sources) {
      source.start(this);
    }
  }

  void stop() {
    if (!_recording) return;
    for (final ProfilingSource source in sources) {
      source.stop(this);
    }
    _recording = false;
    _stoppedUs = now();
    SchedulerBinding.instance.removeTimingsCallback(addFrames);
  }

  void add(ProfileSpan span) {
    if (!_recording) return;
    if (_spans.length == capacity) {
      _spans.removeFirst();
      _dropped = true;
    }
    _spans.add(span);
  }

  /// Newer samples, and what each thread has computed since the recording began.
  void addLoad(Iterable<LoadSample> samples, List<ThreadLoad> threads) {
    if (!_recording) return;
    _load.addAll(samples);
    _threads = threads;
  }

  /// A frame's build and raster run on two threads; the engine reports frames late, so older ones are left out.
  void addFrames(List<FrameTiming> frames) {
    for (final FrameTiming frame in frames) {
      final int build = frame.timestampInMicroseconds(FramePhase.buildStart);
      if (build < _startedUs) continue;
      final Map<String, num> args = <String, num>{'frame': frame.frameNumber};
      add(
        ProfileSpan(
          ProfileStep.uiBuild,
          startUs: build,
          durationUs: frame.buildDuration.inMicroseconds,
          args: args,
        ),
      );
      add(
        ProfileSpan(
          ProfileStep.raster,
          startUs: frame.timestampInMicroseconds(FramePhase.rasterStart),
          durationUs: frame.rasterDuration.inMicroseconds,
          args: args,
        ),
      );
    }
  }

  /// One processed camera frame: the core times the model, and the span ends when its event arrives.
  void addDetection(
    double inferenceMs, {
    required int frame,
    required double fps,
    required int detections,
  }) {
    final int durationUs = (inferenceMs * 1000).round();
    add(
      ProfileSpan(
        ProfileStep.detection,
        startUs: now() - durationUs,
        durationUs: durationUs,
        args: <String, num>{
          'frame': frame,
          'fps': fps,
          'detections': detections,
        },
      ),
    );
  }

  /// One answer of the language model, from the question sent at [sentUs] to its last token.
  void addAnswer(
    int sentUs, {
    required double timeToFirstTokenMs,
    required int tokens,
    required double tokensPerSecond,
  }) => add(
    ProfileSpan(
      ProfileStep.answer,
      startUs: sentUs,
      durationUs: now() - sentUs,
      args: <String, num>{
        'time_to_first_token_ms': timeToFirstTokenMs,
        'tokens': tokens,
        'tokens_per_second': tokensPerSecond,
      },
    ),
  );
}
