/// TP-W5.3: Android's detection, the plugin's newest frame through the Rust detector a few times a second.
library;

import 'dart:async';

import 'dart:ui' show Rect, Size;

import 'package:flutter/foundation.dart';
import 'package:kataglyphis_native_inference/kataglyphis_native_inference.dart';
import 'package:omni_accelerant/src/camera/local_camera_api.dart'
    show FrameRate;
import 'package:omni_accelerant/src/camera_view/detection_overlay.dart';
import 'package:omni_accelerant/src/camera_view/detection_settings.dart';
import 'package:omni_accelerant/src/inference/apk_detector.dart';
import 'package:omni_accelerant/src/profiling/profiling_recorder.dart';
import 'package:omni_accelerant/src/rust/api/onnx.dart';
import 'package:omni_accelerant/src/rust/api/webcam.dart' show DetectionBox;

/// What the overlay and the stats line show: the last frame's kept boxes in its own pixels, the engine and its pace.
@immutable
class FrameDetections {
  const FrameDetections({
    this.boxes = const <DetectionBox>[],
    this.width = 0,
    this.height = 0,
    this.engine = '',
    this.fps,
    this.ms,
    this.error,
    this.noDetector = false,
  });

  final List<DetectionBox> boxes;
  final int width;
  final int height;

  /// `ort on xnnpack · deim_dfine_n_coco.onnx`, as the desktop chips name an engine; empty before the first frame.
  final String engine;

  /// Detected frames per second and milliseconds per detection; `null` for the first frame, which waits for the model.
  final double? fps;
  final double? ms;

  /// Why the last frame failed, as the core said it.
  final String? error;

  /// The APK ships no detector, so nothing is detected.
  final bool noDetector;
}

/// The last frame's boxes as the shared camera overlay draws them, labelled by the detector's class list.
OverlayFrame overlayFrameOf(FrameDetections live, List<String> labels) =>
    OverlayFrame(
      source: Size(live.width.toDouble(), live.height.toDouble()),
      boxes: <OverlayBox>[
        for (final DetectionBox box in live.boxes)
          OverlayBox(
            rect: Rect.fromLTRB(box.x1, box.y1, box.x2, box.y2),
            classId: box.classId.toInt(),
            label: box.classId.toInt() < labels.length
                ? labels[box.classId.toInt()]
                : '${box.classId}',
            score: box.score,
          ),
      ],
    );

/// Pulls a frame each [period] while started, one at a time, and publishes what [detect] finds in [live]. `device` is
/// asked before each frame, so another choice holds from the next one on.
class AndroidFrameDetection {
  AndroidFrameDetection({
    required this.settings,
    String Function()? device,
    Future<String?> Function()? nameModel,
    Future<PluginFrame?> Function()? frame,
    Future<ImageDetectionRun> Function(PluginFrame frame, int number)? detect,
    Duration Function()? clock,
    this.recorder,
    this.period = const Duration(milliseconds: 500),
  }) : _nameModel = nameModel ?? nameApkDetector,
       _clock = clock ?? _runningClock(),
       _frame = frame ?? NativeInferenceChannel.latestFrame,
       _detect =
           detect ??
           ((PluginFrame f, int number) => detectFrame(
             device: device?.call() ?? '',
             rgba: f.rgba,
             width: f.width,
             height: f.height,
             frame: number,
           ));

  static Duration Function() _runningClock() {
    final Stopwatch watch = Stopwatch()..start();
    return () => watch.elapsed;
  }

  /// The threshold and the classes; a change holds from the next frame on.
  final DetectionSettings settings;

  final Future<String?> Function() _nameModel;
  final Duration Function() _clock;
  final Future<PluginFrame?> Function() _frame;
  final Future<ImageDetectionRun> Function(PluginFrame frame, int number)
  _detect;

  /// Injected by tests; the app records with [ProfilingRecorder.instance].
  final ProfilingRecorder? recorder;

  /// Late: only a build that measures reads it, so a release holds none.
  late final ProfilingRecorder _recorder =
      recorder ?? ProfilingRecorder.instance;
  final FrameRate _rate = FrameRate();

  /// How many frames went to the detector; the core's own spans carry the same number.
  int _frames = 0;
  final Duration period;

  final ValueNotifier<FrameDetections> live = ValueNotifier<FrameDetections>(
    const FrameDetections(),
  );

  Timer? _timer;
  bool _busy = false;
  bool _disposed = false;
  bool _modelReady = false;
  String _loggedEngine = '';
  bool _loggedNoFrame = false;

  bool get running => _timer != null;

  /// Names the APK's detector once, then ticks; without a detector it says so in [live] and does not tick.
  Future<void> start() async {
    if (_timer != null || _disposed) return;
    if (!_modelReady) {
      try {
        final String? path = await _nameModel();
        if (_disposed) return;
        if (path == null) {
          _publish(const FrameDetections(noDetector: true));
          debugPrint('frame detection: this APK ships no detector');
          return;
        }
        debugPrint('frame detection: the model is $path');
      } catch (error) {
        // A start that throws would otherwise end as an unhandled error nobody reads.
        debugPrint('frame detection failed to start: $error');
        _publish(FrameDetections(error: '$error'));
        return;
      }
      _modelReady = true;
    }
    if (_timer != null) return;
    // The time it stood still is no slow frame.
    _rate.reset();
    _timer = Timer.periodic(period, (_) => unawaited(tick()));
  }

  /// One frame through the detector, skipped while the last is still running or when the pipeline has none.
  Future<void> tick() async {
    if (_busy) return;
    _busy = true;
    try {
      final Duration asked = _clock();
      final int askedUs = profilingAvailable ? _recorder.now() : 0;
      final PluginFrame? frame = await _frame();
      final int copiedUs = profilingAvailable ? _recorder.now() : 0;
      if (frame == null && !_loggedNoFrame) {
        _loggedNoFrame = true;
        debugPrint('frame detection: no frame from the plugin yet');
      }
      if (frame == null || _timer == null) return;
      final int number = _frames++;
      // The first frame waits for the model to load, which says nothing of the pace.
      if (number > 0) _rate.add(asked);
      final Duration handedOver = _clock();
      final ImageDetectionRun run = await _detect(frame, number);
      final Duration spent = _clock() - handedOver;
      final String engine = run.model.isEmpty
          ? '${run.backend} on ${run.executionProvider}'
          : '${run.backend} on ${run.executionProvider} · ${run.model}';
      final List<DetectionBox> boxes = <DetectionBox>[
        for (final DetectionBox box in run.boxes)
          if (settings.keeps(box.classId.toInt(), box.score)) box,
      ];
      if (profilingAvailable) {
        _record(number, askedUs, copiedUs, boxes.length);
      }
      // Once per engine: the emulator check reads this line from logcat.
      if (engine != _loggedEngine) {
        _loggedEngine = engine;
        debugPrint(
          'frame detection: $engine, ${boxes.length} box(es) in a '
          '${frame.width}x${frame.height} frame',
        );
      }
      if (_timer == null) return;
      _publish(
        FrameDetections(
          boxes: boxes,
          width: frame.width,
          height: frame.height,
          engine: engine,
          fps: _rate.fps > 0 ? _rate.fps : null,
          ms: number > 0 ? spent.inMicroseconds / 1000 : null,
        ),
      );
    } catch (error) {
      debugPrint('frame detection failed: $error');
      _publish(FrameDetections(error: '$error'));
    } finally {
      _busy = false;
    }
  }

  /// The frame's copy out of the plugin, and the detection up to its answer; the core times the steps in between.
  void _record(int number, int askedUs, int copiedUs, int detections) {
    final int answeredUs = _recorder.now();
    _recorder
      ..add(
        ProfileSpan(
          ProfileStep.capture,
          startUs: askedUs,
          durationUs: copiedUs - askedUs,
          args: <String, num>{'frame': number},
        ),
      )
      ..addDetection(
        (answeredUs - copiedUs) / 1000,
        frame: number,
        fps: _rate.fps,
        detections: detections,
      );
  }

  void _publish(FrameDetections value) {
    if (!_disposed) live.value = value;
  }

  /// No more ticks, and no boxes of a stopped picture stay on screen.
  void stop() {
    _timer?.cancel();
    _timer = null;
    _publish(const FrameDetections());
  }

  void dispose() {
    _timer?.cancel();
    _timer = null;
    _disposed = true;
    live.dispose();
  }
}
