import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:omni_accelerant/src/inference/text_engine.dart';
import 'package:omni_accelerant/src/inference/text_engine_stub.dart'
    if (dart.library.js_interop) 'package:omni_accelerant/src/inference/text_engine_web.dart'
    as engine;
import 'package:omni_accelerant/src/rust/api/agent.dart';
import 'package:omni_accelerant/src/rust/api/text.dart';

/// Where the browser's text model stands; it is fetched only after the visitor asks for it.
enum BrowserModelState { unplanned, planning, planned, loading, loaded, failed }

/// The browser's local text model for the playground: planned on sight, loaded on click, one ORT build per worker. A
/// server's answers come through a worker of their own, so another device or model leaves them running.
class BrowserTextModel extends ChangeNotifier {
  BrowserTextModel({TextEngine Function()? createEngine})
    : _createEngine = createEngine ?? engine.createTextEngine;

  final TextEngine Function() _createEngine;
  TextEngine? _engine;
  TextEngine? _serverEngine;
  BrowserTextBackend backend = BrowserTextBackend.auto;

  /// The manifest name of the model to plan and load; [browserTextModels] lists the site's.
  String model = defaultBrowserTextModel;
  BrowserModelState state = BrowserModelState.unplanned;
  TextModelPlan? plan;
  String? errorCode;
  String? errorMessage;
  int bytes = 0;
  int total = 0;
  bool _disposed = false;

  TextEngine get _worker => _engine ??= _createEngine();
  TextEngine get _server => _serverEngine ??= _createEngine();

  bool get loaded => state == BrowserModelState.loaded;

  /// Asks for the model's size and build once; only the two manifests are read.
  Future<void> ensurePlanned() async {
    if (state == BrowserModelState.unplanned) await _plan();
  }

  Future<void> _plan() async {
    state = BrowserModelState.planning;
    _notify();
    final (TextEngine worker, String asked) = (_worker, model);
    final reply = await worker.plan(backend, model: asked);
    // A saved choice restored meanwhile has its own plan on the way; this answer is for the model before it.
    if (state != BrowserModelState.planning ||
        !identical(worker, _engine) ||
        asked != model) {
      return;
    }
    plan = reply.plan ?? plan;
    _settle(reply, BrowserModelState.planned);
  }

  /// Fetches, checks and opens the model; a failed load may be retried.
  Future<void> load() async {
    if (state == BrowserModelState.loading || loaded) return;
    state = BrowserModelState.loading;
    bytes = 0;
    total = plan?.bytes ?? 0;
    errorCode = null;
    errorMessage = null;
    _notify();
    final reply = await _worker.load(backend, (done, all) {
      bytes = done;
      total = all;
      _notify();
    }, model: model);
    plan = reply.plan ?? plan;
    _settle(reply, BrowserModelState.loaded);
  }

  /// Another build needs a worker of its own, so the loaded model goes and the next one is planned.
  void setBackend(BrowserTextBackend next) {
    if (next == backend) return;
    backend = next;
    restart();
  }

  /// Plans in a fresh worker, also after a refused plan: the old worker may be what failed.
  void restart() {
    _engine?.dispose();
    _engine = null;
    _planAnew();
  }

  /// Another model is planned anew; the worker swaps the session once it loads, keeping its ORT build.
  void setModel(String next) {
    if (next == model || state == BrowserModelState.loading) return;
    model = next;
    _planAnew();
  }

  void _planAnew() {
    plan = null;
    errorCode = null;
    errorMessage = null;
    unawaited(_plan());
  }

  /// One chat answer, from [endpoint] when given and from the loaded model otherwise.
  Stream<TextEvent> generate(
    List<TextMessage> messages,
    TextOptions options, {
    TextEndpoint? endpoint,
  }) {
    if (endpoint != null) {
      return _server.generate(messages, options, endpoint: endpoint);
    }
    if (loaded) return _worker.generate(messages, options);
    return Stream<TextEvent>.value(
      textEventOf({
        'ok': false,
        'error': {'code': 'not-loaded', 'message': 'load the model first'},
      })!,
    );
  }

  /// Ends the running chat answer, whoever gives it.
  void cancel() {
    _engine?.cancel();
    _serverEngine?.cancel();
  }

  /// Ends the running agent run, whoever answers it.
  void cancelAgent() {
    _engine?.cancelAgent();
    _serverEngine?.cancelAgent();
  }

  /// OxidANT's agent loop in the worker, on [endpoint] when given and on the loaded model otherwise.
  Stream<AgentEventItem> runAgent(
    List<TextMessage> messages,
    List<TextTool> tools,
    AgentRunOptions options, {
    TextEndpoint? endpoint,
  }) {
    if (endpoint != null) {
      return _server.runAgent(messages, tools, options, endpoint: endpoint);
    }
    if (loaded) return _worker.runAgent(messages, tools, options);
    return Stream<AgentEventItem>.value(
      agentFailedItem('model_load_failed', 'load the model first'),
    );
  }

  void decideAgent(
    String decision,
    String callId, {
    String? reason,
    bool ok = false,
    String content = '',
  }) {
    // The one without a run ignores it.
    for (final TextEngine? engine in <TextEngine?>[_engine, _serverEngine]) {
      engine?.decideAgent(
        decision,
        callId,
        reason: reason,
        ok: ok,
        content: content,
      );
    }
  }

  void _settle(TextEngineReply reply, BrowserModelState success) {
    state = reply.ok ? success : BrowserModelState.failed;
    errorCode = reply.errorCode;
    errorMessage = reply.errorMessage;
    _notify();
  }

  void _notify() {
    if (!_disposed) notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    _engine?.dispose();
    _serverEngine?.dispose();
    super.dispose();
  }
}
