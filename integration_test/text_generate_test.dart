import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:crypto/crypto.dart';

import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:omni_accelerant/Pages/AiPlaygroundPage/ai_playground_controller.dart';
import 'package:omni_accelerant/Pages/AiPlaygroundPage/native_model_store.dart';
import 'package:omni_accelerant/Pages/AiPlaygroundPage/playground_settings.dart';
import 'package:omni_accelerant/src/rust/api/text.dart';
import 'package:omni_accelerant/src/rust/api/text_models.dart';

import 'support/platform.dart';
import 'support/rust_lib.dart';

/// The lane writes the hub's tiny GenAI model and names the root the app downloads OxidANT's llm.lock models into.
/// Windows builds the app in its container and drives it on the host, so the process environment names them there.
String _modelDir(String define, String name) =>
    define.isNotEmpty ? define : (Platform.environment[name] ?? '');
final String _tinyModel = _modelDir(
  const String.fromEnvironment('KATAGLYPHIS_TINY_MODEL_DIR'),
  'KATAGLYPHIS_TINY_MODEL_DIR',
);
final String _modelRoot = _modelDir(
  const String.fromEnvironment('KATAGLYPHIS_LLM_MODEL_ROOT'),
  'KATAGLYPHIS_LLM_MODEL_ROOT',
);

/// One ustar header and its padded data; the app's archives come from GNU tar, whose plain entries look the same.
void _tarEntry(
  BytesBuilder out,
  String name,
  List<int> data, {
  bool dir = false,
}) {
  final header = Uint8List(512);
  void put(int at, String text) => header.setAll(at, ascii.encode(text));
  String octal(int value, int width) =>
      '${value.toRadixString(8).padLeft(width - 1, '0')}\u0000';
  put(0, name);
  put(100, octal(dir ? 0x1ed : 0x1a4, 8));
  put(108, octal(0, 8));
  put(116, octal(0, 8));
  put(124, octal(data.length, 12));
  put(136, octal(0, 12));
  put(148, '        ');
  put(156, dir ? '5' : '0');
  put(257, 'ustar\u000000');
  put(
    148,
    '${header.fold<int>(0, (a, b) => a + b).toRadixString(8).padLeft(6, '0')}\u0000 ',
  );
  out
    ..add(header)
    ..add(data)
    ..add(Uint8List((512 - data.length % 512) % 512));
}

// These tests fetch a released model and load it: longer than the 30 s default on a Windows Debug build.
const _catalogDownload = Timeout(Duration(minutes: 5));

/// The directory as `<name>.tgz`, packed as ModelANT packs a release: every file below `<name>/`.
Uint8List _tgz(String dir, String name) {
  final out = BytesBuilder();
  _tarEntry(out, '$name/', const <int>[], dir: true);
  final root = Directory(dir);
  for (final file in root.listSync(recursive: true).whereType<File>()) {
    final relative = file.path
        .substring(root.path.length + 1)
        .replaceAll(Platform.pathSeparator, '/');
    _tarEntry(out, '$name/$relative', file.readAsBytesSync());
  }
  out.add(Uint8List(1024));
  return Uint8List.fromList(gzip.encode(out.takeBytes()));
}

Future<(String, TextEvent)> _answer(
  String modelDir,
  String prompt,
  int maxNewTokens, {
  String? jsonSchema,
}) async {
  final events = await textGenerate(
    source: TextSource(modelDir: modelDir, provider: 'cpu'),
    messages: <TextMessage>[
      TextMessage(
        toolCalls: const <TextToolCall>[],
        role: 'user',
        content: prompt,
      ),
    ],
    options: TextOptions(
      tools: const <TextTool>[],
      toolChoice: TextToolChoice.auto,
      maxNewTokens: maxNewTokens,
      temperature: 0,
      topP: 1,
      topK: 50,
      jsonSchema: jsonSchema,
      stop: const <String>[],
    ),
  ).toList();
  final text = events
      .where((e) => e.kind == TextEventKind.piece)
      .map((e) => e.text)
      .join();
  return (text, events.last);
}

/// The chain GenAI in the app process, through OxidANT's bridge, with the models the lane fetched.
void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  setUpAll(() async {
    await initRustLibOnce();
  });

  test('the bridge loads the chain GenAI', () {
    expect(
      _tinyModel,
      isNotEmpty,
      reason: 'the lane passes it as --dart-define',
    );
    expect(
      _modelRoot,
      isNotEmpty,
      reason: 'the lane passes it as --dart-define',
    );
    expect(textLocalAvailable(), isTrue);
  });

  test('greedy decoding of the tiny model yields exactly defg', () async {
    final (text, done) = await _answer(_tinyModel, 'abc', 4);
    debugPrint('tiny model answer: $text');
    expect(text, 'defg');
    expect(
      (done.kind, done.finishReason, done.completionTokens),
      (TextEventKind.done, TextFinishReason.length, 4),
    );
  });

  // A failed turn ends the stream as a typed `failed` event since OxidANT's roadmap step 3.
  test('a missing model directory fails the stream with the model-load kind', () async {
    final missing =
        '${Directory.systemTemp.path}${Platform.pathSeparator}omni-no-model-$pid';
    expect(Directory(missing).existsSync(), isFalse);
    final (text, last) = await _answer(missing, 'abc', 4);
    expect((text, last.kind), ('', TextEventKind.failed));
    expect(last.failure?.kind, TextFailureKind.modelLoadFailed);
    expect(
      last.failure?.message,
      startsWith('the model directory could not be loaded'),
    );
  });

  // The hub fixture's schema case: the one legal answer is 7, a token the model alone never predicts.
  test(
    'the tiny model answers a schema whose one legal answer it never predicts',
    () async {
      final (text, done) = await _answer(
        _tinyModel,
        'abc',
        8,
        jsonSchema: '{"enum":[7]}',
      );
      debugPrint('tiny model schema answer: $text');
      expect((text, done.finishReason), ('7', TextFinishReason.stop));
    },
    skip: isArm64Windows()
        ? 'llguidance is not linked on Windows arm64 yet (hub LAI-H2)'
        : false,
  );

  test('a served archive is checked before it is unpacked: a changed byte fails, the right bytes decode defg', () async {
    final archive = _tgz(_tinyModel, 'tiny_download');
    final changed = Uint8List.fromList(archive);
    changed[changed.length ~/ 2] ^= 1;
    final server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
    addTearDown(server.close);
    server.listen((request) async {
      final body = request.uri.path == '/changed.tgz' ? changed : archive;
      request.response.contentLength = body.length;
      request.response.add(body);
      await request.response.close();
    });
    final root = Directory.systemTemp.createTempSync('omni-download-');
    addTearDown(() => root.deleteSync(recursive: true));
    TextModelEntry served(String path) => TextModelEntry(
      name: 'tiny_download',
      file: 'tiny_download.tgz',
      sha256: sha256.convert(archive).toString(),
      url: 'http://127.0.0.1:${server.port}/$path',
    );
    final refused = await textModelDownload(
      entry: served('changed.tgz'),
      root: root.path,
    ).toList();
    expect(refused.last.kind, TextModelEventKind.failed);
    expect(refused.last.failure?.kind, TextModelFailureKind.hashMismatch);
    expect(
      root.listSync(),
      isEmpty,
      reason: 'nothing of a refused archive stays',
    );
    final fetched = await textModelDownload(
      entry: served('tiny_download.tgz'),
      root: root.path,
    ).toList();
    final done = fetched.last;
    expect(
      done.kind,
      TextModelEventKind.done,
      reason: '${done.failure?.message}',
    );
    expect(
      fetched[fetched.length - 2].bytes.toInt(),
      archive.length,
      reason: 'the last progress event counts every byte',
    );
    expect(
      textModelInstalled(entry: served('tiny_download.tgz'), root: root.path),
      done.modelDir,
    );
    final (text, _) = await _answer(done.modelDir!, 'abc', 4);
    expect(text, 'defg');
  });

  test(
    'the playground downloads SmolLM2-135M from the catalog and it names Paris',
    () async {
      final models = NativeModelStore(root: () async => _modelRoot);
      addTearDown(models.dispose);
      await models.load();
      final smol = models.catalog.singleWhere(
        (m) => m.name == 'smollm2_135m_instruct-cpu',
      );
      final dir = await models.download(smol);
      expect(
        dir,
        isNotNull,
        reason: '${models.failure?.message} ${models.error}',
      );
      final playground = AiPlaygroundController()
        ..updateSettings(
          PlaygroundSettings(
            kind: PlaygroundSourceKind.local,
            modelDir: dir!,
            maxNewTokens: 32,
          ),
        );
      addTearDown(playground.dispose);
      playground.send('What is the capital of France?');
      final deadline = DateTime.now().add(const Duration(minutes: 5));
      while (playground.busy && DateTime.now().isBefore(deadline)) {
        await Future<void>.delayed(const Duration(milliseconds: 50));
      }
      final answer = playground.messages.last.text;
      debugPrint('SmolLM2-135M answer: $answer');
      expect((playground.failure, playground.error), (null, null));
      expect(answer, contains('Paris'));
    },
    timeout: _catalogDownload,
  );

  // ModelANT's tool-calling-v1 case `weather-in-paris`, run by the app: the catalog's Qwen3-0.6B, greedy (TP-W6.6).
  test('Qwen3-0.6B from the catalog calls get_weather for Paris, not set_thermostat', () async {
    final models = NativeModelStore(root: () async => _modelRoot);
    addTearDown(models.dispose);
    await models.load();
    final qwen = models.catalog.singleWhere((m) => m.name == 'qwen3_0_6b-cpu');
    final dir = await models.download(qwen);
    expect(
      dir,
      isNotNull,
      reason: '${models.failure?.message} ${models.error}',
    );
    TextTool tool(String name, String description, String parameters) =>
        TextTool(
          name: name,
          description: description,
          parameters: parameters,
          acts: false,
        );
    final events = await textGenerate(
      source: TextSource(modelDir: dir!, provider: 'cpu'),
      messages: <TextMessage>[
        TextMessage(
          toolCalls: const <TextToolCall>[],
          role: 'user',
          content: 'What is the weather in Paris right now?',
        ),
      ],
      options: TextOptions(
        tools: <TextTool>[
          tool(
            'get_weather',
            'Get the current weather in a city.',
            '{"type":"object","properties":{"city":{"type":"string","description":"The city\'s name"}},"required":["city"]}',
          ),
          tool(
            'set_thermostat',
            'Set the home thermostat to a temperature.',
            '{"type":"object","properties":{"celsius":{"type":"number","description":"The target temperature in degrees Celsius"}},"required":["celsius"]}',
          ),
        ],
        toolChoice: TextToolChoice.auto,
        maxNewTokens: 256,
        temperature: 0,
        topP: 1,
        topK: 50,
        stop: const <String>[],
      ),
    ).toList();
    final done = events.last;
    debugPrint(
      'Qwen3-0.6B calls: ${done.toolCalls.map((c) => '${c.name} ${c.arguments}').toList()}',
    );
    expect(done.failure, isNull);
    expect(done.toolCalls, hasLength(1));
    expect(done.toolCalls.single.name, 'get_weather');
    expect(jsonDecode(done.toolCalls.single.arguments), <String, Object?>{
      'city': 'Paris',
    });
  }, timeout: _catalogDownload);

  test(
    'the playground sends seed, response_format and stop to the endpoint',
    () async {
      final server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
      final bodies = <Map<String, Object?>>[];
      server.listen((request) async {
        bodies.add(
          jsonDecode(await utf8.decodeStream(request)) as Map<String, Object?>,
        );
        request.response.headers.contentType = ContentType(
          'text/event-stream',
          '',
        );
        request.response.write(
          'data: {"choices":[{"delta":{"content":"{}"},"finish_reason":null}]}\n\n'
          'data: {"choices":[{"delta":{},"finish_reason":"stop"}],'
          '"usage":{"prompt_tokens":3,"completion_tokens":1}}\n\n'
          'data: [DONE]\n\n',
        );
        await request.response.close();
      });
      addTearDown(server.close);
      final playground = AiPlaygroundController()
        ..updateSettings(
          PlaygroundSettings(
            baseUrl: 'http://127.0.0.1:${server.port}',
            model: 'tiny',
            temperature: 1,
            seed: 7,
            jsonSchema: '{"type":"object"}',
            stop: const <String>['END'],
          ),
        );
      playground.send('hi');
      final deadline = DateTime.now().add(const Duration(seconds: 30));
      while (playground.busy && DateTime.now().isBefore(deadline)) {
        await Future<void>.delayed(const Duration(milliseconds: 50));
      }
      expect(playground.error, isNull);
      expect(playground.messages.last.text, '{}');
      final body = bodies.single;
      debugPrint('recorded request body: ${jsonEncode(body)}');
      expect(body['seed'], 7);
      expect(body['stop'], <String>['END']);
      final format = body['response_format']! as Map<String, Object?>;
      expect(format['type'], 'json_schema');
      expect(
        (format['json_schema']! as Map<String, Object?>)['schema'],
        <String, Object?>{'type': 'object'},
      );
    },
  );
}
