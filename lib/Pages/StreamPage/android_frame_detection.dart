/// TP-W5.3: Android's detection, the plugin's newest frame through the Rust detector a few times a second.
library;

import 'dart:async';

import 'dart:ui' show Rect, Size;

import 'package:flutter/foundation.dart';
import 'package:kataglyphis_native_inference/kataglyphis_native_inference.dart';
import 'package:omni_accelerant/src/camera/local_camera_api.dart'
    show FrameRate;
import 'package:omni_accelerant/src/camera_view/detection_overlay.dart';
import 'package:omni_accelerant/src/inference/native_image_detection.dart'
    show imageDetectionThreshold;
import 'package:omni_accelerant/src/profiling/profiling_recorder.dart';
import 'package:omni_accelerant/src/rust/api/onnx.dart';
import 'package:omni_accelerant/src/rust/api/webcam.dart' show DetectionBox;

/// What the overlay shows: the last frame's confident boxes in its own pixels, and the engine that found them.
@immutable
class FrameDetections {
  const FrameDetections({
    this.boxes = const <DetectionBox>[],
    this.width = 0,
    this.height = 0,
    this.engine = '',
    this.error,
    this.noDetector = false,
  });

  final List<DetectionBox> boxes;
  final int width;
  final int height;

  /// `ort on xnnpack · deim_dfine_n_coco.onnx`, as the desktop chips name an engine; empty before the first frame.
  final String engine;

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

/// Pulls a frame each [period] while started, one at a time, and publishes what [detect] finds in [live].
class AndroidFrameDetection {
  AndroidFrameDetection({
    Future<String?> Function()? modelPath,
    void Function(String path)? useModel,
    Future<PluginFrame?> Function()? frame,
    Future<ImageDetectionRun> Function(PluginFrame frame, int number)? detect,
    this.recorder,
    this.period = const Duration(milliseconds: 500),
  }) : _modelPath = modelPath ?? NativeInferenceChannel.detectorModel,
       _useModel = useModel ?? ((String path) => useAppModel(path: path)),
       _frame = frame ?? NativeInferenceChannel.latestFrame,
       _detect =
           detect ??
           ((PluginFrame f, int number) => detectFrame(
             rgba: f.rgba,
             width: f.width,
             height: f.height,
             frame: number,
           ));

  final Future<String?> Function() _modelPath;
  final void Function(String path) _useModel;
  final Future<PluginFrame?> Function() _frame;
  final Future<ImageDetectionRun> Function(PluginFrame frame, int number)
  _detect;

  /// Injected by tests; the app records with [ProfilingRecorder.instance].
  final ProfilingRecorder? recorder;

  /// Late, as the rate below: only a build that measures reads them, so a release holds neither.
  late final ProfilingRecorder _recorder =
      recorder ?? ProfilingRecorder.instance;
  late final FrameRate _rate = FrameRate();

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
        final String? path = await _modelPath();
        if (_disposed) return;
        if (path == null) {
          _publish(const FrameDetections(noDetector: true));
          debugPrint('frame detection: this APK ships no detector');
          return;
        }
        _useModel(path);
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
    if (profilingAvailable) _rate.reset();
    _timer = Timer.periodic(period, (_) => unawaited(tick()));
  }

  /// One frame through the detector, skipped while the last is still running or when the pipeline has none.
  Future<void> tick() async {
    if (_busy) return;
    _busy = true;
    try {
      final int askedUs = profilingAvailable ? _recorder.now() : 0;
      final PluginFrame? frame = await _frame();
      final int copiedUs = profilingAvailable ? _recorder.now() : 0;
      if (frame == null && !_loggedNoFrame) {
        _loggedNoFrame = true;
        debugPrint('frame detection: no frame from the plugin yet');
      }
      if (frame == null || _timer == null) return;
      final int number = _frames++;
      final ImageDetectionRun run = await _detect(frame, number);
      final String engine = run.model.isEmpty
          ? '${run.backend} on ${run.executionProvider}'
          : '${run.backend} on ${run.executionProvider} · ${run.model}';
      final List<DetectionBox> boxes = <DetectionBox>[
        for (final DetectionBox box in run.boxes)
          if (box.score >= imageDetectionThreshold) box,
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
    // The first frame waits for the model to load, which says nothing of the rate.
    if (number > 0) _rate.add(Duration(microseconds: askedUs));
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
