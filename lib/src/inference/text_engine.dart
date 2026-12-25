import 'dart:convert';

import 'package:omni_accelerant/src/inference/inference_backend.dart';
import 'package:omni_accelerant/src/rust/api/agent.dart';
import 'package:omni_accelerant/src/rust/api/text.dart';

/// Which ORT Web build runs the browser's text model: `auto` takes WebGPU only on a real adapter.
enum BrowserTextBackend { auto, webgpu, cpu }

/// The browser's default text model, which a site without a picker choice loads.
const String defaultBrowserTextModel = 'smollm2_135m_instruct_web';

/// The browser's text models by their manifest name, the default first; `build-docs-site.sh` mirrors each.
const List<String> browserTextModels = <String>[
  defaultBrowserTextModel,
  'qwen3_0_6b',
];

int _int(Map<String, Object?> json, String key) =>
    json[key] is num ? (json[key]! as num).toInt() : 0;

double? _double(Map<String, Object?> json, String key) =>
    json[key] is num ? (json[key]! as num).toDouble() : null;

Map<String, Object?> _map(Map<String, Object?> json, String key) =>
    json[key] is Map ? (json[key]! as Map).cast<String, Object?>() : const {};

/// The text model the site mirrors and the build this browser would run it on; nothing is fetched for it.
class TextModelPlan {
  const TextModelPlan({
    required this.name,
    required this.bytes,
    required this.files,
    required this.release,
    required this.provenance,
    required this.memoryGb,
    required this.ios,
  });

  /// The worker's `planText` or `loadText` answer.
  factory TextModelPlan.fromReply(Map<String, Object?> reply) {
    final text = _map(reply, 'text');
    final device = _map(reply, 'device');
    final release = _map(text, 'release');
    final provenance = _map(reply, 'provenance');
    return TextModelPlan(
      name: text['name'] is String ? text['name']! as String : '',
      bytes: _int(text, 'bytes'),
      files: _int(text, 'files'),
      release: release['tag'] is String ? release['tag']! as String : null,
      provenance: provenance.isEmpty
          ? null
          : InferenceProvenance.fromJson(provenance),
      memoryGb: _double(device, 'memory_gb'),
      ios: device['ios'] == true,
    );
  }

  final String name;

  /// What the browser downloads: the unpacked files, not the release's archive.
  final int bytes;
  final int files;

  /// The ModelANT release tag, or `null` for a model from elsewhere.
  final String? release;
  final InferenceProvenance? provenance;

  /// `navigator.deviceMemory`, which only Chromium reports, rounded and capped at 8.
  final double? memoryGb;
  final bool ios;

  /// iOS ends a tab that holds too much, and under 4 GB the model and ORT crowd out the rest.
  bool get lowMemory => ios || (memoryGb != null && memoryGb! < 4);

  /// Whole megabytes, as the button shows them.
  int get megabytes => (bytes / 1000000).round();
}

/// One answer of the worker to a text step.
class TextEngineReply {
  const TextEngineReply({this.plan, this.errorCode, this.errorMessage});

  const TextEngineReply.refused(String code, String message)
    : this(errorCode: code, errorMessage: message);

  factory TextEngineReply.fromReply(Map<String, Object?> reply) {
    final error = _map(reply, 'error');
    final ok = reply['ok'] == true;
    return TextEngineReply(
      plan: ok || reply['text'] is Map ? TextModelPlan.fromReply(reply) : null,
      errorCode: ok ? null : '${error['code'] ?? 'error'}',
      errorMessage: ok ? null : '${error['message'] ?? ''}',
    );
  }

  final TextModelPlan? plan;
  final String? errorCode;
  final String? errorMessage;

  bool get ok => errorCode == null;
}

/// The browser's text model behind one interface: a module worker on the web, a refusal natively.
abstract interface class TextEngine {
  /// The model's size and the build it would run on; nothing of either is fetched. [model] names a manifest entry.
  Future<TextEngineReply> plan(BrowserTextBackend backend, {String? model});

  /// Fetches and checks every file, keeps them in Cache Storage and opens the session.
  Future<TextEngineReply> load(
    BrowserTextBackend backend,
    void Function(int bytes, int total) onProgress, {
    String? model,
  });

  /// Streams `piece` events, then one `done` or `failed`: the loaded model's answer, or [endpoint]'s when given.
  Stream<TextEvent> generate(
    List<TextMessage> messages,
    TextOptions options, {
    TextEndpoint? endpoint,
  });

  /// Ends the running answer after its current token; an agent run beside it goes on.
  void cancel();

  /// OxidANT's agent loop on the loaded model, or on [endpoint] when given: its events, ending with `done` or `failed`.
  Stream<AgentEventItem> runAgent(
    List<TextMessage> messages,
    List<TextTool> tools,
    AgentRunOptions options, {
    TextEndpoint? endpoint,
  });

  /// Ends the running agent run after its current token; a chat answer beside it goes on.
  void cancelAgent();

  /// Answers the running agent: `approve`, `deny` (with [reason]) or `result` (with [ok] and [content]).
  void decideAgent(
    String decision,
    String callId, {
    String? reason,
    bool ok = false,
    String content = '',
  });

  void dispose();
}

/// A tool as OxidANT's `ToolSpec::from_openai` reads it: OpenAI's shape and the family's `acts` flag.
Map<String, Object?> textToolJson(TextTool tool) => <String, Object?>{
  'type': 'function',
  'acts': tool.acts,
  'function': <String, Object?>{
    'name': tool.name,
    'description': tool.description,
    'parameters': jsonDecode(tool.parameters),
  },
};

/// An OpenAI-compatible endpoint the worker asks instead of a loaded model; [url] is without `/v1`.
typedef TextEndpoint = ({String url, String model, String? apiKey});

/// The endpoint [source] names; null for a model on this device.
TextEndpoint? textEndpointOf(TextSource source) => switch (source.baseUrl) {
  final String url => (
    url: url,
    model: source.model ?? '',
    apiKey: source.apiKey,
  ),
  null => null,
};

/// [endpoint] as the hub's `endpointGen` takes it.
Map<String, Object?> textEndpointJson(TextEndpoint endpoint) => {
  'url': endpoint.url,
  'model': endpoint.model,
  'apiKey': ?endpoint.apiKey,
};

/// The run's budgets beside `generation`, as `text_web`'s `WebAgent` takes them.
Map<String, Object?> agentOptionsJson(AgentRunOptions options) =>
    <String, Object?>{
      'max_steps': options.maxSteps,
      'max_tokens': options.maxTokens,
      'max_millis': options.maxMillis.toInt(),
      'tool_timeout_millis': options.toolTimeoutMillis.toInt(),
      'generation': textOptionsJson(options.generation),
    };

AgentEventKind? _agentKind(Object? kind) => switch (kind) {
  'piece' => AgentEventKind.piece,
  'tool_call' => AgentEventKind.toolCall,
  'approval_needed' => AgentEventKind.approvalNeeded,
  'tool_result' => AgentEventKind.toolResult,
  'step' => AgentEventKind.step,
  'done' => AgentEventKind.done,
  'failed' => AgentEventKind.failed,
  _ => null,
};

String? _string(Map<String, Object?> json, String key) =>
    json[key] is String ? json[key]! as String : null;

int? _maybeInt(Map<String, Object?> json, String key) =>
    json[key] is num ? (json[key]! as num).toInt() : null;

/// One event of `text_web`'s agent, snake case as the native bridge's fields; an unknown kind throws [FormatException].
AgentEventItem agentEventItemOf(Map<String, Object?> json) {
  final kind =
      _agentKind(json['kind']) ??
      (throw FormatException('unknown agent event kind ${json['kind']}'));
  final millis = _maybeInt(json, 'millis_left');
  return AgentEventItem(
    kind: kind,
    text: _string(json, 'text'),
    callId: _string(json, 'call_id'),
    name: _string(json, 'name'),
    argumentsJson: _string(json, 'arguments_json'),
    needsApproval: json['needs_approval'] == true,
    ok: json['ok'] is bool ? json['ok']! as bool : null,
    contentJson: _string(json, 'content_json'),
    error: _string(json, 'error'),
    stepIndex: _maybeInt(json, 'step_index'),
    stepsLeft: _maybeInt(json, 'steps_left'),
    tokensLeft: _maybeInt(json, 'tokens_left'),
    millisLeft: millis == null ? null : BigInt.from(millis),
    finish: _string(json, 'finish'),
    failureKind: _string(json, 'failure_kind'),
    message: _string(json, 'message'),
  );
}

/// A file of the app that did not arrive, or a worker that did not start: only the page itself can bring it.
class MissingPagePart extends TextFailure {
  const MissingPagePart(String message)
    : super(kind: TextFailureKind.modelLoadFailed, message: message);
}

/// A refused run as the agent's own `failed` event.
AgentEventItem agentFailedItem(String failureKind, String message) =>
    AgentEventItem(
      kind: AgentEventKind.failed,
      needsApproval: false,
      failureKind: failureKind,
      message: message,
    );

/// The hub loop's option names (`ort-web-generate.mjs`); an empty schema or stop list is left out.
Map<String, Object?> textOptionsJson(TextOptions options) => <String, Object?>{
  'max_new_tokens': options.maxNewTokens,
  'temperature': options.temperature,
  'top_p': options.topP,
  'top_k': options.topK,
  'seed': ?options.seed,
  if (options.jsonSchema case final schema? when schema.isNotEmpty)
    'json_schema': schema,
  if (options.stop.isNotEmpty) 'stop': options.stop,
};

/// OxidANT's names for the kinds, as its loop and the hub's generators give them: `endpoint_status` and so on.
final Map<String, TextFailureKind> _kindsByName = <String, TextFailureKind>{
  for (final kind in TextFailureKind.values)
    kind.name.replaceAllMapped(
      RegExp('[A-Z]'),
      (capital) => '_${capital[0]!.toLowerCase()}',
    ): kind,
};

/// The worker's refusal codes as the playground's failure kinds; an unknown one is a failed generation.
TextFailureKind textFailureKindOf(String code) =>
    _kindsByName[code] ?? _workerKindOf(code);

TextFailureKind _workerKindOf(String code) => switch (code) {
  'stop_unsupported' => TextFailureKind.invalidOptions,
  'Tokenizer' => TextFailureKind.tokenizerFailed,
  'Template' || 'Messages' => TextFailureKind.chatTemplateFailed,
  'Tools' => TextFailureKind.invalidOptions,
  'not-loaded' ||
  'invalid_model' ||
  'model-missing' ||
  'model-hash-mismatch' ||
  'storage-quota' ||
  'timeout' => TextFailureKind.modelLoadFailed,
  _ => TextFailureKind.generationFailed,
};

TextFinishReason _finish(Object? reason) => switch (reason) {
  'length' => TextFinishReason.length,
  'cancelled' => TextFinishReason.cancelled,
  'tool_calls' => TextFinishReason.toolCalls,
  _ => TextFinishReason.stop,
};

/// The calls of a done reply: `{id, name, arguments}` each, as `text-web-agent.mjs` reads them back.
List<TextToolCall> _toolCalls(Object? calls) => <TextToolCall>[
  if (calls is List)
    for (final call in calls.whereType<Map<Object?, Object?>>())
      TextToolCall(
        id: '${call['id'] ?? ''}',
        name: '${call['name'] ?? ''}',
        arguments: '${call['arguments'] ?? ''}',
      ),
];

/// One worker message of a generate step as the playground's event; `null` for a piece without text.
TextEvent? textEventOf(Map<String, Object?> reply) {
  if (reply['done'] == false) {
    final text = reply['text'];
    return text is String && text.isNotEmpty
        ? TextEvent(
            toolCalls: const <TextToolCall>[],
            kind: TextEventKind.piece,
            text: text,
          )
        : null;
  }
  if (reply['ok'] != true) {
    final error = _map(reply, 'error');
    final message = '${error['message'] ?? ''}';
    return TextEvent(
      toolCalls: const <TextToolCall>[],
      kind: TextEventKind.failed,
      failure: switch ('${error['code'] ?? ''}') {
        'part-missing' || 'worker-failed' => MissingPagePart(message),
        final code => TextFailure(
          kind: textFailureKindOf(code),
          message: message,
        ),
      },
    );
  }
  return TextEvent(
    toolCalls: _toolCalls(reply['tool_calls']),
    kind: TextEventKind.done,
    finishReason: _finish(reply['stop_reason']),
    promptTokens: _int(reply, 'prompt_tokens'),
    completionTokens: _int(reply, 'completion_tokens'),
    thinkingChars: _maybeInt(reply, 'thinking_chars'),
    thinking: reply['thinking'] is String ? reply['thinking'] as String : null,
    timeToFirstTokenMs: _double(reply, 'time_to_first_token_ms'),
    decodeTokensPerSecond: _double(reply, 'decode_tokens_per_s'),
  );
}
