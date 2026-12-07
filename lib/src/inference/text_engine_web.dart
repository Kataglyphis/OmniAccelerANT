import 'dart:async';
import 'dart:convert';
import 'dart:js_interop';

import 'package:web/web.dart' as web;

import 'package:omni_accelerant/src/inference/inference_backend_web.dart';
import 'package:omni_accelerant/src/inference/text_engine.dart';
import 'package:omni_accelerant/src/rust/api/agent.dart';
import 'package:omni_accelerant/src/rust/api/text.dart';

/// The web build's side: a worker of its own, so its ORT build never competes with the Images page's.
TextEngine createTextEngine() => WebTextEngine();

/// Talks to the inference worker's text steps in JSON strings; a step may answer several times until `done`.
class WebTextEngine implements TextEngine {
  WebTextEngine({
    InferenceWorkerFactory? createWorker,
    this.timeout = const Duration(minutes: 10),
  }) : _createWorker = createWorker ?? appInferenceWorker;

  final InferenceWorkerFactory _createWorker;

  /// How long a plan or load may take; the first load fetches over a hundred megabytes.
  final Duration timeout;
  final Map<int, void Function(Map<String, Object?>)> _listeners = {};
  web.Worker? _worker;
  int _nextId = 0;
  int? _generating;
  int? _agentRun;

  @override
  Future<TextEngineReply> plan(BrowserTextBackend backend, {String? model}) =>
      _ask({'op': 'planText', 'backend': backend.name, 'model': ?model});

  @override
  Future<TextEngineReply> load(
    BrowserTextBackend backend,
    void Function(int bytes, int total) onProgress, {
    String? model,
  }) {
    _persistStorage();
    return _ask(
      {'op': 'loadText', 'backend': backend.name, 'model': ?model},
      onProgress: (progress) {
        final bytes = progress['bytes'];
        final total = progress['total'];
        if (bytes is num && total is num) {
          onProgress(bytes.toInt(), total.toInt());
        }
      },
    );
  }

  @override
  Stream<TextEvent> generate(List<TextMessage> messages, TextOptions options) {
    final events = StreamController<TextEvent>();
    final web.Worker worker;
    try {
      worker = _worker ??= _start();
    } on Object catch (failure) {
      return Stream<TextEvent>.value(_failed('worker-failed', '$failure'));
    }
    final id = ++_nextId;
    _generating = id;
    _listeners[id] = (reply) {
      final event = textEventOf(reply);
      if (event != null) events.add(event);
      if (reply['done'] != false) {
        _listeners.remove(id);
        if (_generating == id) _generating = null;
        unawaited(events.close());
      }
    };
    worker.postMessage(
      jsonEncode({
        'id': id,
        'op': 'generate',
        'messages': [
          for (final m in messages) {'role': m.role, 'content': m.content},
        ],
        'options': textOptionsJson(options),
      }).toJS,
    );
    return events.stream;
  }

  @override
  void cancel() {
    final target = _generating ?? _agentRun;
    final worker = _worker;
    if (target == null || worker == null) return;
    worker.postMessage(
      jsonEncode({'id': ++_nextId, 'op': 'cancel', 'target': target}).toJS,
    );
  }

  @override
  Stream<AgentEventItem> runAgent(
    List<TextMessage> messages,
    List<TextTool> tools,
    AgentRunOptions options, {
    AgentEndpoint? endpoint,
  }) {
    final events = StreamController<AgentEventItem>();
    final web.Worker worker;
    try {
      worker = _worker ??= _start();
    } on Object catch (failure) {
      return Stream<AgentEventItem>.value(
        agentFailedItem('library_unavailable', '$failure'),
      );
    }
    final id = ++_nextId;
    _agentRun = id;
    _listeners[id] = (reply) {
      final event = reply['event'];
      if (event is Map) {
        try {
          events.add(agentEventItemOf(event.cast<String, Object?>()));
        } on FormatException catch (e) {
          events.add(agentFailedItem('bridge', e.message));
        }
      }
      if (reply['done'] == false) return;
      _listeners.remove(id);
      if (_agentRun == id) _agentRun = null;
      // A refused run ends with the worker's error, which the loop never emitted.
      if (reply['ok'] != true) {
        final error = reply['error'];
        final detail = error is Map ? error : const <Object?, Object?>{};
        events.add(
          agentFailedItem(
            '${detail['code'] ?? 'error'}',
            '${detail['message'] ?? ''}',
          ),
        );
      }
      unawaited(events.close());
    };
    worker.postMessage(
      jsonEncode({
        'id': id,
        'op': 'agent',
        'messages': [
          for (final m in messages) {'role': m.role, 'content': m.content},
        ],
        'tools': [for (final t in tools) textToolJson(t)],
        'options': agentOptionsJson(options),
        if (endpoint != null) 'endpoint': agentEndpointJson(endpoint),
      }).toJS,
    );
    return events.stream;
  }

  @override
  void decideAgent(
    String decision,
    String callId, {
    String? reason,
    bool ok = false,
    String content = '',
  }) {
    final target = _agentRun;
    final worker = _worker;
    if (target == null || worker == null) return;
    worker.postMessage(
      jsonEncode({
        'id': ++_nextId,
        'op': 'agentDecide',
        'target': target,
        'decision': decision,
        'call_id': callId,
        'reason': ?reason,
        'ok': ok,
        'content': content,
      }).toJS,
    );
  }

  @override
  void dispose() {
    _worker?.terminate();
    _worker = null;
    _failAll('disposed', 'the page closed the worker');
  }

  static TextEvent _failed(String code, String message) => textEventOf({
    'ok': false,
    'error': {'code': code, 'message': message},
  })!;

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

  Future<TextEngineReply> _ask(
    Map<String, Object?> step, {
    void Function(Map<String, Object?>)? onProgress,
  }) async {
    final web.Worker worker;
    try {
      worker = _worker ??= _start();
    } on Object catch (failure) {
      return TextEngineReply.refused('worker-failed', '$failure');
    }
    final id = ++_nextId;
    final answer = Completer<TextEngineReply>();
    _listeners[id] = (reply) {
      if (reply['done'] == false) {
        final progress = reply['progress'];
        if (progress is Map && onProgress != null) {
          onProgress(progress.cast<String, Object?>());
        }
        return;
      }
      _listeners.remove(id);
      // The provenance on the console serves the hand protocol and the Chrome check.
      web.console.info('omni-text ${jsonEncode(reply)}'.toJS);
      answer.complete(TextEngineReply.fromReply(reply));
    };
    worker.postMessage(jsonEncode({'id': id, ...step}).toJS);
    try {
      return await answer.future.timeout(timeout);
    } on TimeoutException {
      _listeners.remove(id);
      return TextEngineReply.refused(
        'timeout',
        'the worker did not answer ${step['op']} within ${timeout.inSeconds} s',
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
    _listeners[json['id']]?.call(json);
  }

  void _failAll(String code, String message) {
    final waiting = _listeners.values.toList();
    _listeners.clear();
    _generating = null;
    _agentRun = null;
    for (final listener in waiting) {
      listener({
        'ok': false,
        'done': true,
        'error': {'code': code, 'message': message},
      });
    }
  }
}

/// Asks the browser to keep the site's storage, so the 141 MB model is not evicted under pressure; only a page may ask, not the worker.
void _persistStorage() {
  try {
    unawaited(
      web.window.navigator.storage.persist().toDart.then<void>(
        (_) {},
        onError: (Object _) {},
      ),
    );
  } on Object catch (_) {
    // A browser without StorageManager loads the model all the same.
  }
}
