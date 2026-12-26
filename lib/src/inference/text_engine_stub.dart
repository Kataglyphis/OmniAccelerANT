import 'package:omni_accelerant/src/inference/inference_backend.dart';
import 'package:omni_accelerant/src/inference/text_engine.dart';
import 'package:omni_accelerant/src/rust/api/agent.dart';
import 'package:omni_accelerant/src/rust/api/text.dart';

/// The native side: the playground's local model runs through OxidANT's bridge there, never ORT Web.
TextEngine createTextEngine() => const _NativeTextEngine();

class _NativeTextEngine implements TextEngine {
  const _NativeTextEngine();

  static const TextEngineReply _refusal = TextEngineReply.refused(
    notWebCode,
    'ORT Web runs in the browser build only',
  );

  @override
  Future<TextEngineReply> plan(
    BrowserTextBackend backend, {
    String? model,
  }) async => _refusal;

  @override
  Future<TextEngineReply> load(
    BrowserTextBackend backend,
    void Function(int bytes, int total) onProgress, {
    String? model,
  }) async => _refusal;

  @override
  Stream<TextEvent> generate(
    List<TextMessage> messages,
    TextOptions options, {
    TextEndpoint? endpoint,
  }) => Stream<TextEvent>.value(
    textEventOf({
      'ok': false,
      'error': {'code': notWebCode, 'message': _refusal.errorMessage},
    })!,
  );

  @override
  void cancel() {}

  @override
  void cancelAgent() {}

  @override
  Stream<AgentEventItem> runAgent(
    List<TextMessage> messages,
    List<TextTool> tools,
    AgentRunOptions options, {
    TextEndpoint? endpoint,
  }) => Stream<AgentEventItem>.value(
    agentFailedItem('library_unavailable', '${_refusal.errorMessage}'),
  );

  @override
  void decideAgent(
    String decision,
    String callId, {
    String? reason,
    bool ok = false,
    String content = '',
  }) {}

  @override
  void dispose() {}
}
