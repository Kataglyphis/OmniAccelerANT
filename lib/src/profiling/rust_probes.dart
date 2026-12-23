import 'dart:async';

import 'package:omni_accelerant/src/profiling/profiling_recorder.dart';
import 'package:omni_accelerant/src/rust/api/profiling.dart' as rust;
import 'package:omni_accelerant/src/rust/frb_generated.dart' show RustLib;

/// The core's profiling calls; tests inject their own, as they load no Rust library.
typedef ProbeApi = ({
  String Function() marker,
  void Function({required bool recording}) setRecording,
  double Function() clockUs,
  List<rust.StageSpan> Function() drain,
  List<rust.LoadSample> Function() drainLoad,
  List<rust.ThreadLoad> Function() threads,
});

final ProbeApi _coreApi = (
  marker: () => RustLib.instance.initialized ? rust.profilingMarker() : '',
  setRecording: rust.profilingSetRecording,
  clockUs: rust.profilingClockUs,
  drain: rust.profilingDrain,
  drainLoad: rust.profilingDrainLoad,
  threads: rust.profilingThreads,
);

/// Whether the app's Rust core measures: a release core and the web's do not.
bool get coreMeasures => _coreApi.marker().isNotEmpty;

/// The Rust core's stage spans and load samples, moved into the recorder while it records and placed on its clock.
class RustProbes implements ProfilingSource {
  RustProbes({this.interval = const Duration(milliseconds: 500), ProbeApi? api})
    : _api = api ?? _coreApi;

  /// How often the core's spans move over; its ring keeps the newest few thousand.
  final Duration interval;
  final ProbeApi _api;
  Timer? _timer;

  /// What to add to a time on the core's clock to get one on the recorder's; both are monotonic.
  double _offsetUs = 0;

  @override
  void start(ProfilingRecorder recorder) {
    // A release core compiles its probes away, and so does the web's; then there is nothing to move.
    if (_api.marker().isEmpty) return;
    _offsetUs = recorder.now() - _api.clockUs();
    _api.setRecording(recording: true);
    _timer = Timer.periodic(interval, (_) => _move(recorder));
  }

  @override
  void stop(ProfilingRecorder recorder) {
    final Timer? timer = _timer;
    if (timer == null) return;
    timer.cancel();
    _timer = null;
    _move(recorder);
    _api.setRecording(recording: false);
  }

  void _move(ProfilingRecorder recorder) {
    for (final rust.StageSpan span in _api.drain()) {
      recorder.add(
        ProfileSpan(
          _step(span.stage),
          startUs: (span.startUs + _offsetUs).round(),
          durationUs: span.durationUs.round(),
          args: <String, num>{'frame': span.frame},
        ),
      );
    }
    final List<rust.LoadSample> load = _api.drainLoad();
    if (load.isEmpty) return;
    recorder.addLoad(load.map(_onRecordersClock), _api.threads());
  }

  rust.LoadSample _onRecordersClock(rust.LoadSample sample) => rust.LoadSample(
    atUs: sample.atUs + _offsetUs,
    appCpu: sample.appCpu,
    machineCpu: sample.machineCpu,
    appMemoryMib: sample.appMemoryMib,
    gpu: sample.gpu,
    gpuMemoryMib: sample.gpuMemoryMib,
  );

  static ProfileStep _step(rust.PipelineStage stage) => switch (stage) {
    rust.PipelineStage.capture => ProfileStep.capture,
    rust.PipelineStage.display => ProfileStep.display,
    rust.PipelineStage.preprocess => ProfileStep.preprocess,
    rust.PipelineStage.model => ProfileStep.model,
    rust.PipelineStage.postprocess => ProfileStep.postprocess,
    rust.PipelineStage.publish => ProfileStep.publish,
  };
}
