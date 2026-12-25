import 'dart:async';
import 'dart:js_interop';

import 'package:web/web.dart' as web;

import 'package:omni_accelerant/src/inference/inference_worker_web.dart';
import 'package:omni_accelerant/src/inference/text_engine.dart';
import 'package:omni_accelerant/src/rust/api/agent.dart';
import 'package:omni_accelerant/src/rust/api/text.dart';

/// The web build's side: a worker of its own, so its ORT build never competes with the Images page's.
TextEngine createTextEngine() => WebTextEngine();

/// The inference worker's text steps; a generate and an agent run answer several times until `done`.
class WebTextEngine implements TextEngine {
  WebTextEngine({
    InferenceWorkerFactory? createWorker,
    // The first load fetches over a hundred megabytes.
    Duration timeout = const Duration(minutes: 10),
  }) : _worker = InferenceWorker(
         create: createWorker,
         timeout: timeout,
         log: 'omni-text',
       );

  final InferenceWorker _worker;
  int? _generating;
  int? _agentRun;

  @override
  Future<TextEngineReply> plan(
    BrowserTextBackend backend, {
    String? model,
  }) async => TextEngineReply.fromReply(
    await _worker.ask({
      'op': 'planText',
      'backend': backend.name,
      'model': ?model,
    }),
  );

  @override
  Future<TextEngineReply> load(
    BrowserTextBackend backend,
    void Function(int bytes, int total) onProgress, {
    String? model,
  }) async {
    _persistStorage();
    return TextEngineReply.fromReply(
      await _worker.ask(
        {'op': 'loadText', 'backend': backend.name, 'model': ?model},
        onProgress: (reply) {
          if (reply['progress'] case {
            'bytes': final num bytes,
            'total': final num total,
          }) {
            onProgress(bytes.toInt(), total.toInt());
          }
        },
      ),
    );
  }

  @override
  Stream<TextEvent> generate(
    List<TextMessage> messages,
    TextOptions options, {
    TextEndpoint? endpoint,
  }) {
    final events = StreamController<TextEvent>();
    late final int id;
    id = _worker.send(
      {
        'op': 'generate',
        'messages': _messagesJson(messages),
        'options': textOptionsJson(options),
        if (endpoint != null) 'endpoint': textEndpointJson(endpoint),
      },
      (reply) {
        final event = textEventOf(reply);
        if (event != null) events.add(event);
        if (reply['done'] == false) return;
        if (_generating == id) _generating = null;
        unawaited(events.close());
      },
    );
    _generating = id;
    return events.stream;
  }

  @override
  void cancel() => _cancel(_generating, const <Map<String, Object?>>[
    {'ok': true, 'done': true, 'stop_reason': 'cancelled'},
  ]);

  @override
  void cancelAgent() => _cancel(_agentRun, const <Map<String, Object?>>[
    {
      'done': false,
      'event': <String, Object?>{'kind': 'done', 'finish': 'cancelled'},
    },
    {'ok': true, 'done': true},
  ]);

  /// Stops the step [target]; [ended] is the worker's own answer to that, for one that cannot give it yet.
  void _cancel(int? target, List<Map<String, Object?>> ended) {
    if (target == null) return;
    _worker
      ..tell({'op': 'cancel', 'target': target})
      ..giveUp(target, ended);
  }

  @override
  Stream<AgentEventItem> runAgent(
    List<TextMessage> messages,
    List<TextTool> tools,
    AgentRunOptions options, {
    TextEndpoint? endpoint,
  }) {
    final events = StreamController<AgentEventItem>();
    late final int id;
    id = _worker.send(
      {
        'op': 'agent',
        'messages': _messagesJson(messages),
        'tools': [for (final t in tools) textToolJson(t)],
        'options': agentOptionsJson(options),
        if (endpoint != null) 'endpoint': textEndpointJson(endpoint),
      },
      (reply) {
        final event = reply['event'];
        if (event is Map) {
          try {
            events.add(agentEventItemOf(event.cast<String, Object?>()));
          } on FormatException catch (e) {
            events.add(agentFailedItem('bridge', e.message));
          }
        }
        if (reply['done'] == false) return;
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
      },
    );
    _agentRun = id;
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
    if (target == null) return;
    _worker.tell({
      'op': 'agentDecide',
      'target': target,
      'decision': decision,
      'call_id': callId,
      'reason': ?reason,
      'ok': ok,
      'content': content,
    });
  }

  @override
  void dispose() => _worker.dispose();

  static List<Map<String, String>> _messagesJson(List<TextMessage> messages) =>
      [
        for (final m in messages) {'role': m.role, 'content': m.content},
      ];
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
