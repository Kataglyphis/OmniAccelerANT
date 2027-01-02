import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:omni_accelerant/src/inference/text_engine.dart';
import 'package:omni_accelerant/src/rust/api/text.dart';

/// Where the playground's answers come from.
enum PlaygroundSourceKind { local, endpoint }

/// A typed server address as the requests need it, with a scheme and without `/v1`; null when it names no server.
String? serverAddressOf(String typed) {
  final String text = typed.trim();
  // Looked for as text: `nas:8080` parses with the scheme `nas`.
  final Uri? uri = Uri.tryParse(text.contains('://') ? text : 'http://$text');
  if (uri == null || !(uri.isScheme('http') || uri.isScheme('https'))) {
    return null;
  }
  // Dart percent-encodes a space into the host, which nobody would find; a password in the address would be saved.
  if (!RegExp(r'^[A-Za-z0-9.:-]+$').hasMatch(uri.host) ||
      uri.userInfo.isNotEmpty ||
      uri.hasQuery ||
      uri.hasFragment) {
    return null;
  }
  return '$uri'.replaceFirst(RegExp(r'(/v1)?/*$'), '');
}

/// The playground's backend and generation settings, for the chat and the agent; they name no server until a person does.
class PlaygroundSettings {
  const PlaygroundSettings({
    this.kind = PlaygroundSourceKind.endpoint,
    this.modelDir = '',
    this.provider = 'cpu',
    this.baseUrl = '',
    this.model = '',
    this.apiKey = '',
    this.systemPrompt = '',
    this.maxNewTokens = 1024,
    this.temperature = 0.0,
    this.topP = 1.0,
    this.topK = 50,
    this.seed,
    this.jsonSchema = '',
    this.stop = const <String>[],
    this.browserBackend = BrowserTextBackend.auto,
    this.browserModel = defaultBrowserTextModel,
  });

  /// The web build's start: the mirrored model in the browser, sampled as a chat model likes it.
  const PlaygroundSettings.browser()
    : this(
        kind: PlaygroundSourceKind.local,
        // The browser's models are small and slow: one that repeats itself stops sooner.
        maxNewTokens: 256,
        temperature: 0.7,
        topP: 0.9,
      );

  /// What a field takes on this platform when nobody chose it.
  static PlaygroundSettings get platformDefault =>
      kIsWeb ? const PlaygroundSettings.browser() : const PlaygroundSettings();

  /// Who answers before anyone chose: a model on this device where one runs, otherwise a server the chat asks for.
  static PlaygroundSettings firstStart({required bool localAvailable}) =>
      platformDefault.copyWith(
        kind: localAvailable
            ? PlaygroundSourceKind.local
            : PlaygroundSourceKind.endpoint,
      );

  /// Restores what [toJson] wrote; a missing field keeps its default, a mistyped one throws [FormatException].
  factory PlaygroundSettings.fromJson(Map<String, Object?> json) {
    final d = platformDefault;
    final kindName = _read<String>(json, 'kind', d.kind.name);
    final kind = PlaygroundSourceKind.values.where((k) => k.name == kindName);
    if (kind.isEmpty) {
      throw FormatException('unknown playground source kind: $kindName');
    }
    final backendName = _read<String>(
      json,
      'browserBackend',
      d.browserBackend.name,
    );
    final backend = BrowserTextBackend.values.where(
      (b) => b.name == backendName,
    );
    if (backend.isEmpty) {
      throw FormatException('unknown browser backend: $backendName');
    }
    final browserModel = _read(json, 'browserModel', d.browserModel);
    if (!browserTextModels.contains(browserModel)) {
      throw FormatException('unknown browser model: $browserModel');
    }
    return PlaygroundSettings(
      kind: kind.single,
      modelDir: _read(json, 'modelDir', d.modelDir),
      provider: _read(json, 'provider', d.provider),
      baseUrl: _read(json, 'baseUrl', d.baseUrl),
      model: _read(json, 'model', d.model),
      systemPrompt: _read(json, 'systemPrompt', d.systemPrompt),
      maxNewTokens: _read(json, 'maxNewTokens', d.maxNewTokens),
      temperature: _read<num>(json, 'temperature', d.temperature).toDouble(),
      topP: _read<num>(json, 'topP', d.topP).toDouble(),
      topK: _read(json, 'topK', d.topK),
      seed: _read<int?>(json, 'seed', null),
      jsonSchema: _read(json, 'jsonSchema', d.jsonSchema),
      stop: <String>[
        for (final s in _read<List<Object?>>(json, 'stop', const <Object?>[]))
          if (s is String) s else throw FormatException('a stop string is $s'),
      ],
      browserBackend: backend.single,
      browserModel: browserModel,
    );
  }

  final PlaygroundSourceKind kind;

  /// A GenAI model directory, for [PlaygroundSourceKind.local].
  final String modelDir;

  /// `cpu`, `cuda` or `dml`, for [PlaygroundSourceKind.local].
  final String provider;
  final String baseUrl;
  final String model;

  /// Held in memory only: [toJson] leaves it out, so no saved file carries it.
  final String apiKey;
  final String systemPrompt;
  final int maxNewTokens;

  /// 0 decodes greedily.
  final double temperature;

  /// The nucleus: the fewest tokens whose probability reaches it; 1 keeps all.
  final double topP;

  /// The highest-scoring tokens a draw picks from; 0 keeps the whole vocabulary.
  final int topK;

  /// Which ORT Web build runs the browser's model.
  final BrowserTextBackend browserBackend;

  /// The browser model's manifest name, one of [browserTextModels].
  final String browserModel;

  /// Repeats a sampled answer; null draws a fresh one each time.
  final int? seed;

  /// A JSON schema the answer must follow; empty for free text.
  final String jsonSchema;

  /// Strings that end the answer; the answer excludes them.
  final List<String> stop;

  /// The model that answers, by name: the folder's last part, the [browser]'s pick, or the server's model.
  String answeringModel({required bool browser}) => switch (kind) {
    PlaygroundSourceKind.endpoint => model,
    PlaygroundSourceKind.local when browser => browserModel,
    PlaygroundSourceKind.local =>
      modelDir
              .split(RegExp(r'[\\/]'))
              .where((String part) => part.trim().isNotEmpty)
              .lastOrNull ??
          '',
  };

  /// Whether a server can be asked; OxidANT's own client refuses a request without a model.
  bool namesServer({required bool modelNeeded}) =>
      baseUrl.isNotEmpty && (model.isNotEmpty || !modelNeeded);

  /// These settings with the unpacked model [name] in [dir], on the device its export is made for.
  PlaygroundSettings withModel(String name, String dir) => copyWith(
    modelDir: dir,
    provider: name.endsWith('-dml')
        ? 'dml'
        : provider == 'dml'
        ? 'cpu'
        : provider,
  );

  PlaygroundSettings copyWith({
    PlaygroundSourceKind? kind,
    String? modelDir,
    String? provider,
    String? baseUrl,
    String? model,
    String? apiKey,
    String? systemPrompt,
    int? maxNewTokens,
    double? temperature,
    double? topP,
    int? topK,
    int? seed,
    bool clearSeed = false,
    String? jsonSchema,
    List<String>? stop,
    BrowserTextBackend? browserBackend,
    String? browserModel,
  }) => PlaygroundSettings(
    kind: kind ?? this.kind,
    modelDir: modelDir ?? this.modelDir,
    provider: provider ?? this.provider,
    baseUrl: baseUrl ?? this.baseUrl,
    model: model ?? this.model,
    apiKey: apiKey ?? this.apiKey,
    systemPrompt: systemPrompt ?? this.systemPrompt,
    maxNewTokens: maxNewTokens ?? this.maxNewTokens,
    temperature: temperature ?? this.temperature,
    topP: topP ?? this.topP,
    topK: topK ?? this.topK,
    seed: clearSeed ? null : seed ?? this.seed,
    jsonSchema: jsonSchema ?? this.jsonSchema,
    stop: stop ?? this.stop,
    browserBackend: browserBackend ?? this.browserBackend,
    browserModel: browserModel ?? this.browserModel,
  );

  /// Everything but [apiKey], which stays out of every store.
  Map<String, Object?> toJson() => <String, Object?>{
    'kind': kind.name,
    'modelDir': modelDir,
    'provider': provider,
    'baseUrl': baseUrl,
    'model': model,
    'systemPrompt': systemPrompt,
    'maxNewTokens': maxNewTokens,
    'temperature': temperature,
    'topP': topP,
    'topK': topK,
    'seed': seed,
    'jsonSchema': jsonSchema,
    'stop': stop,
    'browserBackend': browserBackend.name,
    'browserModel': browserModel,
  };

  /// The bridge's source: the model directory, or the endpoint with its model and key.
  TextSource source() => kind == PlaygroundSourceKind.local
      ? TextSource(modelDir: modelDir, provider: provider)
      : TextSource(
          provider: provider,
          baseUrl: baseUrl,
          model: model.isEmpty ? null : model,
          apiKey: apiKey.isEmpty ? null : apiKey,
        );

  TextOptions options() => TextOptions(
    tools: const <TextTool>[],
    toolChoice: TextToolChoice.auto,
    maxNewTokens: maxNewTokens,
    temperature: temperature,
    topP: topP,
    topK: topK,
    seed: seed,
    jsonSchema: jsonSchema.isEmpty ? null : jsonSchema,
    stop: stop,
  );
}

T _read<T>(Map<String, Object?> json, String key, T fallback) {
  if (!json.containsKey(key)) return fallback;
  final value = json[key];
  if (value is T) return value;
  throw FormatException('playground setting $key is $value, not a $T');
}
