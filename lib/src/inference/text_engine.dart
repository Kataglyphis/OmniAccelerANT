import 'package:omni_accelerant/src/inference/inference_backend.dart';
import 'package:omni_accelerant/src/rust/api/text.dart';

/// Which ORT Web build runs the browser's text model: `auto` takes WebGPU only on a real adapter.
enum BrowserTextBackend { auto, webgpu, cpu }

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
  /// The model's size and the build it would run on; nothing of either is fetched.
  Future<TextEngineReply> plan(BrowserTextBackend backend);

  /// Fetches and checks every file, keeps them in Cache Storage and opens the session.
  Future<TextEngineReply> load(
    BrowserTextBackend backend,
    void Function(int bytes, int total) onProgress,
  );

  /// Streams `piece` events, then one `done` or `failed`.
  Stream<TextEvent> generate(List<TextMessage> messages, TextOptions options);

  /// Ends the running answer after its current token.
  void cancel();

  void dispose();
}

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

/// The worker's refusal codes as the playground's failure kinds; an unknown one is a failed generation.
TextFailureKind textFailureKindOf(String code) => switch (code) {
  'json_schema_unsupported' => TextFailureKind.jsonSchemaUnsupported,
  'invalid_options' || 'stop_unsupported' => TextFailureKind.invalidOptions,
  'context_length_exceeded' => TextFailureKind.contextLengthExceeded,
  'Tokenizer' => TextFailureKind.tokenizerFailed,
  'Template' || 'Messages' => TextFailureKind.chatTemplateFailed,
  'not-loaded' ||
  'invalid_model' ||
  'model-missing' ||
  'model-hash-mismatch' ||
  'worker-failed' ||
  'timeout' => TextFailureKind.modelLoadFailed,
  _ => TextFailureKind.generationFailed,
};

TextFinishReason _finish(Object? reason) => switch (reason) {
  'length' => TextFinishReason.length,
  'cancelled' => TextFinishReason.cancelled,
  _ => TextFinishReason.stop,
};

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
    return TextEvent(
      toolCalls: const <TextToolCall>[],
      kind: TextEventKind.failed,
      failure: TextFailure(
        kind: textFailureKindOf('${error['code'] ?? ''}'),
        message: '${error['message'] ?? ''}',
      ),
    );
  }
  return TextEvent(
    toolCalls: const <TextToolCall>[],
    kind: TextEventKind.done,
    finishReason: _finish(reply['stop_reason']),
    promptTokens: _int(reply, 'prompt_tokens'),
    completionTokens: _int(reply, 'completion_tokens'),
    timeToFirstTokenMs: _double(reply, 'time_to_first_token_ms'),
    decodeTokensPerSecond: _double(reply, 'decode_tokens_per_s'),
  );
}
