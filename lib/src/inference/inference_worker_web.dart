import 'dart:async';
import 'dart:convert';
import 'dart:js_interop';
import 'dart:js_interop_unsafe';

import 'package:web/web.dart' as web;

/// Makes the module worker; a test hands in one of its own.
typedef InferenceWorkerFactory = web.Worker Function();

/// The app's worker, beside `ort/` in the built app, resolved against the page's base href.
web.Worker appInferenceWorker() => web.Worker(
  'inference/inference_worker.mjs'.toJS,
  web.WorkerOptions(type: 'module'),
);

/// What a step carries beside its JSON, under [name]: a copy, or with [transfer] the object itself.
typedef StepAttachment = ({String name, JSObject data, bool transfer});

/// The page's end of `inference_worker.mjs`: JSON strings both ways, so dart2js and dart2wasm pass the same plain
/// values, and each answer goes to its step by the id. The first step starts the worker, and so does the one after a failure.
class InferenceWorker {
  InferenceWorker({
    InferenceWorkerFactory? create,
    required this.timeout,
    required this.log,
  }) : _create = create ?? appInferenceWorker;

  final InferenceWorkerFactory _create;

  /// How long [ask] waits for a step's last answer.
  final Duration timeout;

  /// The first word of this worker's lines on the console.
  final String log;

  final Map<int, void Function(Map<String, Object?>)> _listeners = {};
  web.Worker? _worker;
  int _nextId = 0;

  /// Whether the running worker has answered yet. Until then its own scripts may be late, or never come.
  bool _heard = false;

  /// Sends [step] and returns its id. [onReply] hears each answer until the one without `done: false`; a failed worker
  /// answers with a refusal, and never before this returns.
  int send(
    Map<String, Object?> step,
    void Function(Map<String, Object?> reply) onReply, {
    StepAttachment? attachment,
  }) {
    final id = ++_nextId;
    _listeners[id] = onReply;
    final web.Worker worker;
    try {
      worker = _worker ??= _start();
    } on Object catch (failure) {
      scheduleMicrotask(() => _give(id, _refusal('worker-failed', '$failure')));
      return id;
    }
    final request = jsonEncode({'id': id, ...step}).toJS;
    if (attachment == null) {
      worker.postMessage(request);
    } else {
      final carried = JSObject()
        ..setProperty('request'.toJS, request)
        ..setProperty(attachment.name.toJS, attachment.data);
      worker.postMessage(
        carried,
        <JSObject>[if (attachment.transfer) attachment.data].toJS,
      );
    }
    return id;
  }

  /// Sends [step] and waits for its last answer, a refusal after [timeout]; [onProgress] hears the ones before it.
  Future<Map<String, Object?>> ask(
    Map<String, Object?> step, {
    void Function(Map<String, Object?> reply)? onProgress,
    StepAttachment? attachment,
  }) async {
    final answer = Completer<Map<String, Object?>>();
    final id = send(step, (reply) {
      if (reply['done'] == false) {
        onProgress?.call(reply);
        return;
      }
      // The provenance on the console serves the hand protocol and the Chrome check.
      web.console.info('$log ${jsonEncode(reply)}'.toJS);
      answer.complete(reply);
    }, attachment: attachment);
    try {
      return await answer.future.timeout(timeout);
    } on TimeoutException {
      _listeners.remove(id);
      return _refusal(
        'timeout',
        'the worker did not answer ${step['op']} within ${timeout.inSeconds} s',
      );
    }
  }

  /// Sends [step] and waits for no answer; a worker that does not run has nothing to hear.
  void tell(Map<String, Object?> step) =>
      _worker?.postMessage(jsonEncode({'id': ++_nextId, ...step}).toJS);

  /// Ends step [id] here with [replies] if its worker has not answered yet, as that one hears no message either. It
  /// goes too once nothing waits for it, so that the next step gets a new one instead of the same late file.
  void giveUp(int id, List<Map<String, Object?>> replies) {
    if (_heard || !_listeners.containsKey(id)) return;
    for (final reply in replies) {
      _give(id, reply);
    }
    if (_listeners.isEmpty) _end('stopped', 'nothing waits for the worker');
  }

  /// Ends the worker and refuses what still waits.
  void dispose() => _end('disposed', 'the page closed the worker');

  web.Worker _start() {
    final worker = _create();
    _heard = false;
    worker.onmessage = ((web.MessageEvent event) => _answer(event.data)).toJS;
    // A worker whose script or import fails to load only says so here.
    worker.onerror = ((web.Event event) {
      event.preventDefault();
      _end(
        'worker-failed',
        event.isA<web.ErrorEvent>()
            ? (event as web.ErrorEvent).message
            : 'the worker did not start',
      );
    }).toJS;
    return worker;
  }

  void _end(String code, String message) {
    _worker?.terminate();
    _worker = null;
    for (final id in _listeners.keys.toList()) {
      _give(id, _refusal(code, message));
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
    _heard = true;
    _give(reply['id'], reply.cast<String, Object?>());
    // Firefox keeps a failed import as long as its worker lives, so the next step gets a new one.
    if (reply['error'] case {'code': 'part-missing'}) {
      _end('part-missing', 'a part of this page did not load');
    }
  }

  void _give(Object? id, Map<String, Object?> reply) {
    final listener = reply['done'] == false
        ? _listeners[id]
        : _listeners.remove(id);
    listener?.call(reply);
  }

  static Map<String, Object?> _refusal(String code, String message) => {
    'ok': false,
    'done': true,
    'error': {'code': code, 'message': message},
  };
}
