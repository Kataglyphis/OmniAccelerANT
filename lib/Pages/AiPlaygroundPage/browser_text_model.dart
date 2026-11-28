import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:omni_accelerant/src/inference/text_engine.dart';
import 'package:omni_accelerant/src/inference/text_engine_stub.dart'
    if (dart.library.js_interop) 'package:omni_accelerant/src/inference/text_engine_web.dart'
    as engine;
import 'package:omni_accelerant/src/rust/api/text.dart';

/// Where the browser's text model stands; it is fetched only after the visitor asks for it.
enum BrowserModelState { unplanned, planning, planned, loading, loaded, failed }

/// The browser's local text model for the playground: planned on sight, loaded on click, one ORT build per worker.
class BrowserTextModel extends ChangeNotifier {
  BrowserTextModel({TextEngine Function()? createEngine})
    : _createEngine = createEngine ?? engine.createTextEngine;

  final TextEngine Function() _createEngine;
  TextEngine? _engine;
  BrowserTextBackend backend = BrowserTextBackend.auto;
  BrowserModelState state = BrowserModelState.unplanned;
  TextModelPlan? plan;
  String? errorCode;
  String? errorMessage;
  int bytes = 0;
  int total = 0;
  bool _disposed = false;

  TextEngine get _worker => _engine ??= _createEngine();

  bool get loaded => state == BrowserModelState.loaded;

  /// Asks for the model's size and build once; only the two manifests are read.
  Future<void> ensurePlanned() async {
    if (state == BrowserModelState.unplanned) await _plan();
  }

  Future<void> _plan() async {
    state = BrowserModelState.planning;
    _notify();
    final reply = await _worker.plan(backend);
    if (state != BrowserModelState.planning) return;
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
    });
    plan = reply.plan ?? plan;
    _settle(reply, BrowserModelState.loaded);
  }

  /// Another build needs a worker of its own, so the loaded model goes and the next one is planned.
  void setBackend(BrowserTextBackend next) {
    if (next == backend) return;
    backend = next;
    _engine?.dispose();
    _engine = null;
    state = BrowserModelState.unplanned;
    plan = null;
    errorCode = null;
    errorMessage = null;
    _notify();
    unawaited(_plan());
  }

  Stream<TextEvent> generate(List<TextMessage> messages, TextOptions options) =>
      loaded
      ? _worker.generate(messages, options)
      : Stream<TextEvent>.value(
          textEventOf({
            'ok': false,
            'error': {'code': 'not-loaded', 'message': 'load the model first'},
          })!,
        );

  void cancel() => _engine?.cancel();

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
    super.dispose();
  }
}
