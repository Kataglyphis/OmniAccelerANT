import 'dart:async';
import 'dart:convert';

import 'package:anthology/Widgets/Chat/agent_event.dart';
import 'package:anthology/Widgets/Chat/agent_transcript.dart';
import 'package:omni_accelerant/Pages/AiPlaygroundPage/agent/agent_acts.dart';
import 'package:omni_accelerant/Pages/AiPlaygroundPage/browser_text_model.dart';
import 'package:omni_accelerant/src/inference/text_engine.dart';
import 'package:omni_accelerant/src/rust/api/agent.dart';
import 'package:omni_accelerant/src/rust/api/text.dart';

/// The bridge calls a session makes; widget tests hand in a fake.
abstract interface class AgentBridge {
  Stream<AgentEventItem> run({
    required TextSource source,
    required List<TextMessage> messages,
    required List<TextTool> tools,
    required AgentRunOptions options,
  });

  void approve(String callId);

  void deny(String callId, String? reason);

  void cancel();

  void toolResult(String callId, {required bool ok, required String content});
}

/// OxidANT's agent loop: it answers the read tools itself and waits on Dart for every act.
class RustAgentBridge implements AgentBridge {
  const RustAgentBridge();

  @override
  Stream<AgentEventItem> run({
    required TextSource source,
    required List<TextMessage> messages,
    required List<TextTool> tools,
    required AgentRunOptions options,
  }) => agentRun(
    source: source,
    messages: messages,
    tools: tools,
    options: options,
  );

  @override
  void approve(String callId) => agentApprove(callId: callId);

  @override
  void deny(String callId, String? reason) =>
      agentDeny(callId: callId, reason: reason);

  @override
  void cancel() => agentCancel();

  @override
  void toolResult(String callId, {required bool ok, required String content}) =>
      agentToolResult(callId: callId, ok: ok, contentJson: content);
}

/// The web build's bridge: OxidANT's loop in the inference worker, on the browser's loaded model or on an endpoint.
class BrowserAgentBridge implements AgentBridge {
  BrowserAgentBridge(this.model, {List<TextTool> Function()? readTools})
    : _readTools = readTools ?? agentReadTools;

  final BrowserTextModel model;
  final List<TextTool> Function() _readTools;

  /// The worker answers the read tools as a target without their data; a [source] with a `baseUrl` is the endpoint.
  @override
  Stream<AgentEventItem> run({
    required TextSource source,
    required List<TextMessage> messages,
    required List<TextTool> tools,
    required AgentRunOptions options,
  }) => model.runAgent(
    messages,
    <TextTool>[..._readTools(), ...tools],
    options,
    endpoint: textEndpointOf(source),
  );

  @override
  void approve(String callId) => model.decideAgent('approve', callId);

  @override
  void deny(String callId, String? reason) =>
      model.decideAgent('deny', callId, reason: reason);

  @override
  void cancel() => model.cancelAgent();

  @override
  void toolResult(String callId, {required bool ok, required String content}) =>
      model.decideAgent('result', callId, ok: ok, content: content);
}

T _field<T>(T? value, AgentEventItem item, String name) =>
    value ??
    (throw FormatException('agent ${item.kind.name} event without $name'));

/// OxidANT's flat event as ANThology's [AgentEvent]; a field its kind needs and lacks throws [FormatException].
AgentEvent agentEventOf(AgentEventItem item) => switch (item.kind) {
  AgentEventKind.piece => AgentPiece(_field(item.text, item, 'text')),
  AgentEventKind.toolCall => AgentToolCall(
    callId: _field(item.callId, item, 'call_id'),
    name: _field(item.name, item, 'name'),
    argumentsJson: _field(item.argumentsJson, item, 'arguments_json'),
    needsApproval: item.needsApproval,
  ),
  AgentEventKind.approvalNeeded => AgentApprovalNeeded(
    _field(item.callId, item, 'call_id'),
  ),
  AgentEventKind.toolResult => AgentToolResult(
    callId: _field(item.callId, item, 'call_id'),
    ok: _field(item.ok, item, 'ok'),
    contentJson: item.contentJson ?? '',
    error: item.error,
  ),
  AgentEventKind.step => AgentStep(
    index: _field(item.stepIndex, item, 'step_index'),
    budgetLeft: AgentBudget(
      steps: _field(item.stepsLeft, item, 'steps_left'),
      tokens: _field(item.tokensLeft, item, 'tokens_left'),
      millis: _field(item.millisLeft, item, 'millis_left').toInt(),
    ),
  ),
  AgentEventKind.done => AgentDone(
    AgentFinish.values.firstWhere(
      (f) => f.name == item.finish,
      orElse: () =>
          throw FormatException('agent done: unknown finish ${item.finish}'),
    ),
  ),
  AgentEventKind.failed => AgentFailed(
    failureKind: _field(item.failureKind, item, 'failure_kind'),
    message: item.message ?? '',
  ),
};

/// One run of OxidANT's loop with the acts this target offers; an act runs only after [approve].
class BridgeAgentSession implements AgentSession {
  BridgeAgentSession({
    required List<AgentAct> acts,
    required TextSource source,
    required List<TextMessage> messages,
    required AgentRunOptions options,
    this.bridge = const RustAgentBridge(),
  }) : _acts = <String, AgentAct>{
         for (final act in acts)
           if (act.available) act.name: act,
       } {
    _run = bridge
        .run(
          source: source,
          messages: messages,
          tools: <TextTool>[for (final act in _acts.values) act.tool],
          options: options,
        )
        .listen(_seen, onError: _broke, onDone: _end);
  }

  final AgentBridge bridge;
  final Map<String, AgentAct> _acts;

  @override
  final AgentTranscript transcript = AgentTranscript();

  // Broadcast: only a caller without a view listens, and an unheard event must not pile up.
  final StreamController<AgentEvent> _events =
      StreamController<AgentEvent>.broadcast();
  late final StreamSubscription<AgentEventItem> _run;

  /// Act calls waiting for the user, by call id.
  final Map<String, AgentToolCall> _waiting = <String, AgentToolCall>{};

  final Completer<void> _finished = Completer<void>();

  /// The loop was told to end, so it waits for nothing any more.
  bool _ending = false;

  /// Completes once the loop's stream ended, or [close] dropped it.
  Future<void> get finished => _finished.future;

  /// The names of the acts that ran, in order.
  final List<String> ran = <String>[];

  /// The model's words so far.
  final StringBuffer answer = StringBuffer();

  /// The tools this run offers beside OxidANT's read tools.
  List<String> get offered => _acts.keys.toList();

  /// Every event as it comes, for a caller that answers the run without a view.
  Stream<AgentEvent> get events => _events.stream;

  void _add(AgentEvent event) {
    transcript.apply(event);
    _events.add(event);
  }

  void _seen(AgentEventItem item) {
    final AgentEvent event;
    try {
      event = agentEventOf(item);
    } on FormatException catch (e) {
      return _broke(e);
    }
    if (_events.isClosed) return;
    switch (event) {
      case AgentToolCall(needsApproval: true):
        _waiting[event.callId] = event;
      case AgentPiece(:final text):
        answer.write(text);
      default:
    }
    _add(event);
  }

  void _end() {
    if (_events.isClosed) return;
    // A loop that ends without a word would leave its question open for good.
    if (transcript.running) _add(const AgentDone(AgentFinish.cancelled));
    _waiting.clear();
    unawaited(_events.close());
    _finished.complete();
  }

  void _broke(Object failure) {
    if (_events.isClosed) return;
    _add(AgentFailed(failureKind: 'bridge', message: failure.toString()));
  }

  @override
  Future<void> approve(String callId) async {
    final call = _waiting.remove(callId);
    // A second tap, or one after the end, must not run the act again.
    if (call == null) return;
    final AgentCallView? shown = transcript.call(callId);
    transcript.approve(callId);
    bridge.approve(callId);
    final (ok, content) = await _act(call);
    // The loop gave up on the act. Its next call can have the same id, and would take this result for its own.
    if (_ending || !transcript.running || shown?.contentJson != null) return;
    bridge.toolResult(callId, ok: ok, content: content);
  }

  Future<(bool, String)> _act(AgentToolCall call) async {
    final act = _acts[call.name];
    if (act == null) {
      return (false, '${call.name} is no tool on this target');
    }
    try {
      final arguments = jsonDecode(
        call.argumentsJson.isEmpty ? '{}' : call.argumentsJson,
      );
      if (arguments is! Map<String, Object?>) {
        return (false, 'the arguments must be a JSON object');
      }
      final result = await act.run(arguments);
      ran.add(act.name);
      return (true, jsonEncode(result));
    } on FormatException catch (e) {
      return (false, 'the arguments are no JSON: ${e.message}');
    } on AgentActError catch (e) {
      return (false, e.message);
    } on Object catch (e) {
      // The loop waits for an answer; a bridge or platform error is the model's to read.
      return (false, '${call.name} failed: $e');
    }
  }

  @override
  Future<void> deny(String callId, {String? reason}) async {
    if (_waiting.remove(callId) == null) return;
    transcript.deny(callId);
    bridge.deny(callId, reason);
  }

  @override
  Future<void> stop() async {
    _ending = true;
    bridge.cancel();
  }

  /// Ends the run and drops its stream, as leaving the page does.
  Future<void> close() async {
    unawaited(stop());
    await _run.cancel();
    _end();
  }
}
