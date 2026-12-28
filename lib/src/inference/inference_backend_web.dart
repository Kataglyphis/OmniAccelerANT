import 'dart:js_interop';
import 'dart:typed_data';

import 'package:web/web.dart' as web;

import 'package:omni_accelerant/src/camera/local_camera_api.dart';
import 'package:omni_accelerant/src/camera/local_camera_web.dart';
import 'package:omni_accelerant/src/inference/inference_backend.dart';
import 'package:omni_accelerant/src/inference/inference_worker_web.dart';
import 'package:omni_accelerant/src/inference/text_engine.dart';
import 'package:omni_accelerant/src/profiling/profiling_recorder.dart'
    show profilingAvailable;

/// The web build's side: the worker plans and loads the hub's ORT Web build off the UI thread.
/// [detector] is where it detects: a worker runs one ORT build, so another choice takes another backend (TP-W4.4).
InferenceBackend createInferenceBackend({
  BrowserTextBackend detector = BrowserTextBackend.auto,
}) => WebInferenceBackend(detector: detector);

/// The inference worker's detection steps.
class WebInferenceBackend implements InferenceBackend {
  WebInferenceBackend({
    InferenceWorkerFactory? createWorker,
    // The first load fetches tens of megabytes.
    Duration timeout = const Duration(minutes: 5),
    this.detector = BrowserTextBackend.auto,
  }) : _worker = InferenceWorker(
         create: createWorker,
         timeout: timeout,
         log: 'omni-inference',
       );

  /// The detector's backend, as the assistant's: auto is WebGPU on a real GPU, otherwise the CPU build.
  final BrowserTextBackend detector;

  final InferenceWorker _worker;

  @override
  Future<InferenceProbe> plan() => _ask({'op': 'plan'});

  @override
  Future<InferenceProbe> load() => _ask({'op': 'load'});

  @override
  Future<InferenceProbe> detect(Uint8List image, {required double threshold}) =>
      _ask(
        {'op': 'detect', 'threshold': threshold},
        // A copy of its own, not transferred: the page still shows the image from these bytes.
        attachment: (
          name: 'image',
          data: Uint8List.fromList(image).buffer.toJS,
          transfer: false,
        ),
      );

  @override
  Future<InferenceProbe> classNames() => _ask({'op': 'classNames'});

  @override
  Future<InferenceProbe> detectFrame(
    CameraFrame frame, {
    required double threshold,
  }) {
    if (frame is! WebCameraFrame) {
      return Future.value(
        const InferenceProbe.refused(
          'no-frame',
          'a browser frame comes from the browser camera',
        ),
      );
    }
    return _ask(
      {
        'op': 'detectFrame',
        'threshold': threshold,
        if (profilingAvailable) 'origin': web.window.performance.timeOrigin,
      },
      // Transferred, not copied: the worker reads it once and closes it, so video memory is freed per frame.
      attachment: (name: 'frame', data: frame.bitmap, transfer: true),
    );
  }

  @override
  void dispose() => _worker.dispose();

  Future<InferenceProbe> _ask(
    Map<String, Object?> step, {
    StepAttachment? attachment,
  }) async => InferenceProbe.fromReply(
    await _worker.ask({
      ...step,
      'backend': detector.name,
    }, attachment: attachment),
  );
}
