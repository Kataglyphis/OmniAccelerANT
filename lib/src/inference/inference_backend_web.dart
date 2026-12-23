import 'dart:async';
import 'dart:convert';
import 'dart:js_interop';
import 'dart:js_interop_unsafe';
import 'dart:typed_data';

import 'package:web/web.dart' as web;

import 'package:omni_accelerant/src/camera/local_camera_api.dart';
import 'package:omni_accelerant/src/camera/local_camera_web.dart';
import 'package:omni_accelerant/src/inference/inference_backend.dart';
import 'package:omni_accelerant/src/inference/text_engine.dart';
import 'package:omni_accelerant/src/profiling/profiling_recorder.dart'
    show profilingAvailable;

/// Makes the module worker; a test hands in one of its own.
typedef InferenceWorkerFactory = web.Worker Function();

/// The app's worker, beside `ort/` in the built app, resolved against the page's base href.
web.Worker appInferenceWorker() => web.Worker(
  'inference/inference_worker.mjs'.toJS,
  web.WorkerOptions(type: 'module'),
);

/// The web build's side: the worker plans and loads the hub's ORT Web build off the UI thread.
/// [detector] is where it detects: a worker runs one ORT build, so another choice takes another backend (TP-W4.4).
InferenceBackend createInferenceBackend({
  BrowserTextBackend detector = BrowserTextBackend.auto,
}) => WebInferenceBackend(detector: detector);

/// Talks to the inference worker in JSON strings, so dart2js and dart2wasm pass the same plain values.
class WebInferenceBackend implements InferenceBackend {
  WebInferenceBackend({
    InferenceWorkerFactory? createWorker,
    this.timeout = const Duration(minutes: 5),
    this.detector = BrowserTextBackend.auto,
  }) : _createWorker = createWorker ?? appInferenceWorker;

  /// The detector's backend, as the AI page's: auto is WebGPU on a real GPU, otherwise the CPU build.
  final BrowserTextBackend detector;

  final InferenceWorkerFactory _createWorker;

  /// How long one step may take; the first load fetches tens of megabytes.
  final Duration timeout;
  final Map<int, Completer<InferenceProbe>> _pending = {};
  web.Worker? _worker;
  int _nextId = 0;

  @override
  Future<InferenceProbe> plan() => _ask('plan');

  @override
  Future<InferenceProbe> load() => _ask('load');

  @override
  Future<InferenceProbe> detect(Uint8List image, {double threshold = 0.4}) =>
      _ask('detect', image: image, threshold: threshold);

  @override
  Future<InferenceProbe> classNames() => _ask('classNames');

  @override
  Future<InferenceProbe> detectFrame(
    CameraFrame frame, {
    double threshold = 0.4,
  }) {
    if (frame is! WebCameraFrame) {
      return Future.value(
        const InferenceProbe.refused(
          'no-frame',
          'a browser frame comes from the browser camera',
        ),
      );
    }
    return _ask('detectFrame', frame: frame.bitmap, threshold: threshold);
  }

  @override
  void dispose() {
    _worker?.terminate();
    _worker = null;
    _failAll('disposed', 'the page closed the worker');
  }

  web.Worker _start() {
    final worker = _createWorker();
    worker.onmessage = ((web.MessageEvent event) => _answer(event.data)).toJS;
    // A worker whose script or import fails to load only says so here; the next step starts a new one.
    worker.onerror = ((web.Event event) {
      event.preventDefault();
      _worker?.terminate();
      _worker = null;
      final message = event.isA<web.ErrorEvent>()
          ? (event as web.ErrorEvent).message
          : 'the worker did not start';
      _failAll('worker-failed', message);
    }).toJS;
    return worker;
  }

  Future<InferenceProbe> _ask(
    String op, {
    Uint8List? image,
    JSObject? frame,
    double? threshold,
  }) async {
    final web.Worker worker;
    try {
      worker = _worker ??= _start();
    } on Object catch (failure) {
      return InferenceProbe.refused('worker-failed', '$failure');
    }
    final id = ++_nextId;
    final answer = Completer<InferenceProbe>();
    _pending[id] = answer;
    final request = jsonEncode({
      'id': id,
      'op': op,
      'threshold': ?threshold,
      'backend': detector.name,
      if (profilingAvailable && frame != null)
        'origin': web.window.performance.timeOrigin,
    });
    if (frame != null) {
      // Transferred, not copied: the worker reads it once and closes it, so video memory is freed per frame.
      final carried = JSObject()
        ..setProperty('request'.toJS, request.toJS)
        ..setProperty('frame'.toJS, frame);
      worker.postMessage(carried, [frame].toJS);
    } else if (image == null) {
      worker.postMessage(request.toJS);
    } else {
      // A copy of its own, not transferred: the page still shows the image from these bytes.
      final carried = JSObject()
        ..setProperty('request'.toJS, request.toJS)
        ..setProperty('image'.toJS, Uint8List.fromList(image).buffer.toJS);
      worker.postMessage(carried);
    }
    try {
      return await answer.future.timeout(timeout);
    } on TimeoutException {
      _pending.remove(id);
      return InferenceProbe.refused(
        'timeout',
        'the worker did not answer $op within ${timeout.inSeconds} s',
      );
    }
  }

  void _answer(JSAny? data) {
    final Object? reply;
    try {
      reply = data.isA<JSString>()
          ? jsonDecode((data as JSString).toDart)
          : null;
    } on FormatException {
      return;
    }
    if (reply is! Map) return;
    final json = reply.cast<String, Object?>();
    final answer = _pending.remove(json['id']);
    if (answer == null) return;
    // The provenance on the console serves the hand protocol and the Chrome check.
    web.console.info('omni-inference ${jsonEncode(json)}'.toJS);
    answer.complete(InferenceProbe.fromReply(json));
  }

  void _failAll(String code, String message) {
    final waiting = _pending.values.toList();
    _pending.clear();
    for (final answer in waiting) {
      answer.complete(InferenceProbe.refused(code, message));
    }
  }
}
