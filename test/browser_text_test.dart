// The browser's text model in the AI Playground against a fake engine: plan on sight, load on click, stream, stop and refusals.
@TestOn('vm')
library;

import 'package:anthology/material_compatibility.dart';

import 'dart:async';

import 'package:anthology/l10n/anthology_localizations.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:omni_accelerant/Pages/AiPlaygroundPage/agent/agent_session.dart';
import 'package:omni_accelerant/Pages/AiPlaygroundPage/ai_playground_controller.dart';
import 'package:omni_accelerant/Pages/AiPlaygroundPage/ai_playground_page.dart';
import 'package:omni_accelerant/Pages/AiPlaygroundPage/browser_text_model.dart';
import 'package:omni_accelerant/Pages/AiPlaygroundPage/playground_settings.dart';
import 'package:omni_accelerant/Pages/AiPlaygroundPage/text_client.dart';
import 'package:omni_accelerant/l10n/app_localizations.dart';
import 'package:omni_accelerant/src/inference/text_engine.dart';
import 'package:omni_accelerant/src/rust/api/agent.dart';
import 'package:omni_accelerant/src/rust/api/text.dart';

/// The worker's planText answer: 141 MB on JSPI's WebGPU, or on the CPU build.
Map<String, Object?> _reply({
  bool gpu = true,
  double? memory = 8,
  bool ios = false,
  String name = 'smollm2_135m_instruct_web',
  int bytes = 140800000,
}) => <String, Object?>{
  'ok': true,
  'provenance': <String, Object?>{
    'build': gpu ? 'jspi' : 'cpu',
    'provider': gpu ? 'webgpu' : 'wasm',
    'reason': gpu ? 'jspi-webgpu' : 'no-adapter',
  },
  'text': <String, Object?>{
    'name': name,
    'bytes': bytes,
    'files': 6,
    'release': <String, Object?>{'tag': 'smollm2_135m_instruct_web-v1'},
  },
  'device': <String, Object?>{'memory_gb': memory, 'ios': ios},
};

/// Records each step; a generate answers through [running], which the test feeds.
class _FakeEngine implements TextEngine {
  _FakeEngine({this.planned});

  final Map<String, Object?>? planned;
  final List<BrowserTextBackend> plans = <BrowserTextBackend>[];
  final List<BrowserTextBackend> loads = <BrowserTextBackend>[];

  /// The model each plan and load named.
  final List<String?> models = <String?>[];
  final List<String> decided = <String>[];
  List<TextTool> agentTools = const <TextTool>[];
  Map<String, Object?>? agentOptions;
  StreamController<AgentEventItem>? agent;
  final List<TextOptions> asked = <TextOptions>[];
  StreamController<TextEvent>? running;
  Completer<TextEngineReply>? loading;
  AgentEndpoint? agentEndpoint;
  int cancels = 0;
  bool disposed = false;

  @override
  Future<TextEngineReply> plan(
    BrowserTextBackend backend, {
    String? model,
  }) async {
    plans.add(backend);
    models.add(model);
    return TextEngineReply.fromReply(planned ?? _reply());
  }

  @override
  Future<TextEngineReply> load(
    BrowserTextBackend backend,
    void Function(int bytes, int total) onProgress, {
    String? model,
  }) {
    loads.add(backend);
    models.add(model);
    onProgress(70400000, 140800000);
    loading = Completer<TextEngineReply>();
    return loading!.future;
  }

  @override
  Stream<TextEvent> generate(List<TextMessage> messages, TextOptions options) {
    asked.add(options);
    running = StreamController<TextEvent>();
    return running!.stream;
  }

  @override
  void cancel() => cancels++;

  @override
  Stream<AgentEventItem> runAgent(
    List<TextMessage> messages,
    List<TextTool> tools,
    AgentRunOptions options, {
    AgentEndpoint? endpoint,
  }) {
    agentTools = tools;
    agentOptions = agentOptionsJson(options);
    agentEndpoint = endpoint;
    agent = StreamController<AgentEventItem>();
    return agent!.stream;
  }

  @override
  void decideAgent(
    String decision,
    String callId, {
    String? reason,
    bool ok = false,
    String content = '',
  }) => decided.add('$decision $callId ${reason ?? '-'} $ok $content'.trim());

  @override
  void dispose() => disposed = true;

  void stream(List<Map<String, Object?>> replies) {
    for (final reply in replies) {
      final event = textEventOf(reply);
      if (event != null) running!.add(event);
    }
    unawaited(running!.close());
  }
}

/// A worker that never came up.
class _RefusedPlan extends _FakeEngine {
  @override
  Future<TextEngineReply> plan(
    BrowserTextBackend backend, {
    String? model,
  }) async => const TextEngineReply.refused('worker-failed', 'Failed to fetch');
}

/// Keeps each plan waiting until the test answers it.
class _SlowPlans extends _FakeEngine {
  final List<Completer<TextEngineReply>> answers =
      <Completer<TextEngineReply>>[];

  @override
  Future<TextEngineReply> plan(BrowserTextBackend backend, {String? model}) =>
      (answers..add(Completer<TextEngineReply>())).last.future;
}

/// The web client's routing without the web: the browser model for the local source.
class _BrowserClient implements TextClient {
  _BrowserClient(this.browser);

  @override
  final BrowserTextModel browser;

  @override
  bool get localAvailable => true;

  @override
  Stream<TextEvent> generate(
    PlaygroundSettings settings,
    List<TextMessage> messages,
  ) => browser.generate(messages, settings.options());

  @override
  void cancel() => browser.cancel();
}

Widget _localized(Widget child) => MaterialApp(
  builder: anthologyMaterialBuilder,
  localizationsDelegates: <LocalizationsDelegate<dynamic>>[
    AppLocalizations.delegate,
    ...anthologyLocalizationsDelegates,
    AnthologyLocalizations.delegate,
  ],
  supportedLocales: AppLocalizations.supportedLocales,
  home: Scaffold(body: SingleChildScrollView(child: child)),
);

Future<(AiPlaygroundController, _FakeEngine)> _open(
  WidgetTester tester, {
  Map<String, Object?>? planned,
}) async {
  tester.view.physicalSize = const Size(1280, 3000);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  final engine = _FakeEngine(planned: planned);
  final controller = AiPlaygroundController(
    client: _BrowserClient(BrowserTextModel(createEngine: () => engine)),
  )..updateSettings(const PlaygroundSettings.browser());
  await tester.pumpWidget(_localized(AiPlaygroundView(controller: controller)));
  await tester.pumpAndSettle();
  return (controller, engine);
}

void main() {
  test('a streamed piece, the last answer and a refusal become the playground\'s events', () {
    expect(
      textEventOf(<String, Object?>{
        'id': 3,
        'done': false,
        'token': 5,
        'text': 'Par',
      })!.text,
      'Par',
    );
    expect(
      textEventOf(<String, Object?>{'done': false, 'text': ''}),
      isNull,
      reason: 'a held-back byte token adds nothing',
    );
    final done = textEventOf(<String, Object?>{
      'ok': true,
      'done': true,
      'stop_reason': 'cancelled',
      'completion_tokens': 4,
      'time_to_first_token_ms': 120.5,
      'decode_tokens_per_s': 12.2,
    })!;
    expect(
      (
        done.kind,
        done.finishReason,
        done.completionTokens,
        done.decodeTokensPerSecond,
      ),
      (TextEventKind.done, TextFinishReason.cancelled, 4, 12.2),
    );
    final refused = textEventOf(<String, Object?>{
      'ok': false,
      'done': true,
      'error': <String, Object?>{
        'code': 'json_schema_unsupported',
        'message': 'no grammar engine',
      },
    })!;
    expect(
      (refused.kind, refused.failure!.kind),
      (TextEventKind.failed, TextFailureKind.jsonSchemaUnsupported),
    );
    final called = textEventOf(<String, Object?>{
      'ok': true,
      'done': true,
      'stop_reason': 'tool_calls',
      'thinking_chars': 12,
      'tool_calls': <Object?>[
        <String, Object?>{
          'id': 'call_0',
          'name': 'get_weather',
          'arguments': '{"city":"Paris"}',
        },
      ],
    })!;
    expect(
      (called.finishReason, called.thinkingChars),
      (TextFinishReason.toolCalls, 12),
    );
    expect(called.toolCalls, const <TextToolCall>[
      TextToolCall(
        id: 'call_0',
        name: 'get_weather',
        arguments: '{"city":"Paris"}',
      ),
    ]);
    expect(textFailureKindOf('Template'), TextFailureKind.chatTemplateFailed);
    expect(textFailureKindOf('Tools'), TextFailureKind.invalidOptions);
    expect(
      textFailureKindOf('model-hash-mismatch'),
      TextFailureKind.modelLoadFailed,
    );
    expect(textFailureKindOf('storage-quota'), TextFailureKind.modelLoadFailed);
    // Every code endpoint-generate.mjs throws has its own words.
    for (final (code, kind) in <(String, TextFailureKind)>[
      ('endpoint_unreachable', TextFailureKind.endpointUnreachable),
      ('endpoint_status', TextFailureKind.endpointStatus),
      ('endpoint_timed_out', TextFailureKind.endpointTimedOut),
      ('stream_line_too_long', TextFailureKind.streamLineTooLong),
    ]) {
      expect(textFailureKindOf(code), kind);
    }
    expect(
      textFailureKindOf('something new'),
      TextFailureKind.generationFailed,
    );
  });

  test('the options use the hub loop\'s names and leave out an empty schema and stop list', () {
    const browser = PlaygroundSettings.browser();
    expect(
      (
        browser.kind,
        browser.temperature,
        browser.topP,
        browser.topK,
        browser.maxNewTokens,
      ),
      (PlaygroundSourceKind.local, 0.7, 0.9, 50, 256),
    );
    expect(textOptionsJson(browser.options()), <String, Object?>{
      'max_new_tokens': 256,
      'temperature': 0.7,
      'top_p': 0.9,
      'top_k': 50,
    });
    final full = browser.copyWith(
      seed: 7,
      jsonSchema: '{"type":"object"}',
      stop: <String>['END'],
      topK: 0,
    );
    expect(
      textOptionsJson(full.options()),
      containsPair('json_schema', '{"type":"object"}'),
    );
    expect(textOptionsJson(full.options())['seed'], 7);
    expect(textOptionsJson(full.options())['stop'], <String>['END']);
    expect(textOptionsJson(full.options())['top_k'], 0);
  });

  test(
    'settings keep top_p, top_k, the browser backend and model across a save',
    () {
      final saved = const PlaygroundSettings.browser().copyWith(
        topK: 20,
        browserBackend: BrowserTextBackend.cpu,
        browserModel: 'qwen3_0_6b',
      );
      final back = PlaygroundSettings.fromJson(saved.toJson());
      expect(
        (back.topP, back.topK, back.browserBackend, back.browserModel),
        (0.9, 20, BrowserTextBackend.cpu, 'qwen3_0_6b'),
      );
      expect(
        const PlaygroundSettings.browser().browserModel,
        'smollm2_135m_instruct_web',
      );
      expect(
        () => PlaygroundSettings.fromJson(<String, Object?>{
          'browserBackend': 'npu',
        }),
        throwsFormatException,
      );
      expect(
        () => PlaygroundSettings.fromJson(<String, Object?>{
          'browserModel': 'gpt',
        }),
        throwsFormatException,
      );
    },
  );

  test("the agent's events, options and tools take text_web's JSON shapes", () {
    final call = agentEventItemOf(<String, Object?>{
      'kind': 'tool_call',
      'call_id': 'c1',
      'name': 'pick',
      'arguments_json': '{"n":7}',
      'needs_approval': true,
    });
    expect(
      (
        call.kind,
        call.callId,
        call.name,
        call.argumentsJson,
        call.needsApproval,
      ),
      (AgentEventKind.toolCall, 'c1', 'pick', '{"n":7}', true),
    );
    final step = agentEventItemOf(<String, Object?>{
      'kind': 'step',
      'step_index': 0,
      'steps_left': 3,
      'tokens_left': 900,
      'millis_left': 4000,
    });
    expect(
      (step.stepIndex, step.stepsLeft, step.tokensLeft, step.millisLeft),
      (0, 3, 900, BigInt.from(4000)),
    );
    expect(
      agentEventItemOf(<String, Object?>{'kind': 'done', 'finish': 'budget'})
          .finish,
      'budget',
    );
    expect(
      () => agentEventItemOf(<String, Object?>{'kind': 'later'}),
      throwsFormatException,
    );
    expect(
      textToolJson(
        const TextTool(
          name: 'set_x',
          description: 'Sets x.',
          parameters: '{"type":"object"}',
          acts: true,
        ),
      ),
      <String, Object?>{
        'type': 'function',
        'acts': true,
        'function': <String, Object?>{
          'name': 'set_x',
          'description': 'Sets x.',
          'parameters': <String, Object?>{'type': 'object'},
        },
      },
    );
    expect(
      agentOptionsJson(
        AgentRunOptions(
          maxSteps: 4,
          maxTokens: 512,
          maxMillis: BigInt.from(60000),
          toolTimeoutMillis: BigInt.from(5000),
          generation: const PlaygroundSettings.browser().options(),
        ),
      ),
      <String, Object?>{
        'max_steps': 4,
        'max_tokens': 512,
        'max_millis': 60000,
        'tool_timeout_millis': 5000,
        'generation': textOptionsJson(
          const PlaygroundSettings.browser().options(),
        ),
      },
    );
  });

  test("the browser bridge runs the worker's loop with the read tools and the acts, and forwards each decision", () async {
    final engine = _FakeEngine();
    final model = BrowserTextModel(createEngine: () => engine);
    addTearDown(model.dispose);
    const read = TextTool(
      name: 'webcam_status',
      description: 'r',
      parameters: '{}',
      acts: false,
    );
    const act = TextTool(
      name: 'set_observant_settings',
      description: 'a',
      parameters: '{}',
      acts: true,
    );
    final bridge = BrowserAgentBridge(
      model,
      readTools: () => const <TextTool>[read],
    );
    final options = AgentRunOptions(
      maxSteps: 2,
      maxTokens: 64,
      maxMillis: BigInt.from(1000),
      toolTimeoutMillis: BigInt.from(500),
      generation: const PlaygroundSettings.browser().options(),
    );
    final before = await bridge
        .run(
          source: const TextSource(provider: 'cpu'),
          messages: const <TextMessage>[],
          tools: const <TextTool>[act],
          options: options,
        )
        .toList();
    expect(
      (before.single.kind, engine.agent),
      (AgentEventKind.failed, null),
      reason: 'nothing runs before the load',
    );
    unawaited(
      bridge
          .run(
            source: const TextSource(
              provider: 'cpu',
              baseUrl: 'http://e:1',
              model: 'm',
              apiKey: 'k',
            ),
            messages: const <TextMessage>[],
            tools: const <TextTool>[act],
            options: options,
          )
          .drain<void>(),
    );
    expect(engine.agentEndpoint, (
      url: 'http://e:1',
      model: 'm',
      apiKey: 'k',
    ), reason: 'with no model loaded, an endpoint source runs the loop there');
    expect(engine.agentTools, const <TextTool>[read, act]);
    engine.agentEndpoint = null;
    final loading = model.load();
    engine.loading!.complete(TextEngineReply.fromReply(_reply()));
    await loading;
    final events = bridge.run(
      source: const TextSource(provider: 'cpu'),
      messages: const <TextMessage>[],
      tools: const <TextTool>[act],
      options: options,
    );
    expect(engine.agentTools, const <TextTool>[read, act]);
    expect(engine.agentOptions!['max_steps'], 2);
    bridge
      ..approve('c1')
      ..toolResult('c1', ok: true, content: '{"set":true}')
      ..deny('c2', 'no')
      ..cancel();
    expect(engine.decided, <String>[
      'approve c1 - false',
      'result c1 - true {"set":true}',
      'deny c2 no false',
    ]);
    expect(engine.cancels, 1);
    engine.agent!.add(
      agentEventItemOf(<String, Object?>{
        'kind': 'done',
        'finish': 'cancelled',
      }),
    );
    unawaited(engine.agent!.close());
    final after = await events.toList();
    expect(after.single.finish, 'cancelled');
  });

  test('a picked model is planned and loaded by its name; a load in flight keeps it', () async {
    final engine = _FakeEngine();
    final model = BrowserTextModel(createEngine: () => engine);
    addTearDown(model.dispose);
    await model.ensurePlanned();
    model.setModel('qwen3_0_6b');
    await pumpEventQueue();
    final loading = model.load();
    model.setModel('smollm2_135m_instruct_web');
    engine.loading!.complete(TextEngineReply.fromReply(_reply()));
    await loading;
    expect(engine.models, <String?>[
      'smollm2_135m_instruct_web',
      'qwen3_0_6b',
      'qwen3_0_6b',
    ]);
    expect((model.model, model.loaded), ('qwen3_0_6b', true));
  });

  test(
    'a plan for the model before is ignored once another is picked',
    () async {
      final engine = _SlowPlans();
      final model = BrowserTextModel(createEngine: () => engine);
      addTearDown(model.dispose);
      final first = model.ensurePlanned();
      model.setModel('qwen3_0_6b');
      engine.answers.last.complete(
        TextEngineReply.fromReply(_reply(name: 'qwen3_0_6b', bytes: 900000000)),
      );
      await pumpEventQueue();
      engine.answers.first.complete(TextEngineReply.fromReply(_reply()));
      await first;
      expect((model.model, model.plan!.megabytes), ('qwen3_0_6b', 900));
    },
  );

  test('little memory or iOS warns; 4 GB or an unknown amount does not', () {
    TextModelPlan plan({double? memory, bool ios = false}) =>
        TextModelPlan.fromReply(_reply(memory: memory, ios: ios));
    expect(plan(memory: 2).lowMemory, isTrue);
    expect(plan(memory: 4).lowMemory, isFalse);
    expect(
      plan().lowMemory,
      isFalse,
      reason: 'Firefox and Safari report no deviceMemory',
    );
    expect(plan(memory: 8, ios: true).lowMemory, isTrue);
    expect(plan(memory: 8).megabytes, 141);
    expect(plan().release, 'smollm2_135m_instruct_web-v1');
  });

  test('the model plans once, loads only when asked, and a new backend gets a worker of its own', () async {
    final engines = <_FakeEngine>[];
    final model = BrowserTextModel(
      createEngine: () {
        final engine = _FakeEngine();
        engines.add(engine);
        return engine;
      },
    );
    await model.ensurePlanned();
    await model.ensurePlanned();
    expect(engines.single.plans.length, 1);
    expect(engines.single.loads, isEmpty);
    final refused = await model
        .generate(
          const <TextMessage>[],
          const PlaygroundSettings.browser().options(),
        )
        .single;
    expect(
      refused.failure!.kind,
      TextFailureKind.modelLoadFailed,
      reason: 'nothing answers before the load',
    );
    final loading = model.load();
    expect(
      (model.state, model.bytes, model.total),
      (BrowserModelState.loading, 70400000, 140800000),
    );
    engines.single.loading!.complete(TextEngineReply.fromReply(_reply()));
    await loading;
    expect(model.loaded, isTrue);
    model.setBackend(BrowserTextBackend.cpu);
    await pumpEventQueue();
    expect(engines.first.disposed, isTrue);
    expect((engines.length, model.loaded), (2, false));
    expect(engines.last.plans, <BrowserTextBackend>[BrowserTextBackend.cpu]);
  });

  testWidgets(
    'the page shows the English notice and the size, and fetches nothing before the click',
    (tester) async {
      final (_, engine) = await _open(tester);
      expect(find.textContaining('answers in English only'), findsOneWidget);
      expect(find.text('Load model (141 MB)'), findsOneWidget);
      expect(find.textContaining('Runs on WebGPU.'), findsOneWidget);
      expect(
        tester.widget<TextField>(find.byType(TextField).first).enabled,
        isFalse,
      );
      expect(find.text('Load the model first'), findsOneWidget);
      expect(find.text('What is the capital of France?'), findsNothing);
      expect(engine.plans.length, 1);
      expect(engine.loads, isEmpty);
      await tester.tap(find.text('Load model (141 MB)'));
      await tester.pump();
      expect(engine.loads, <BrowserTextBackend>[BrowserTextBackend.auto]);
      expect(
        find.text('Downloading and checking: 70 of 141 MB'),
        findsOneWidget,
      );
      engine.loading!.complete(TextEngineReply.fromReply(_reply(gpu: false)));
      await tester.pumpAndSettle();
      expect(
        find.text(
          'Model loaded and checked by SHA-256; runs on CPU (WebAssembly)',
        ),
        findsOneWidget,
      );
    },
  );

  testWidgets(
    'a quota too small for the model is named on the page (TP-W8.4)',
    (tester) async {
      final (_, engine) = await _open(tester);
      await tester.tap(find.text('Load model (141 MB)'));
      await tester.pump();
      engine.loading!.complete(
        const TextEngineReply.refused(
          'storage-quota',
          'the model needs 141 MB, the browser lets this site keep 50 MB more',
        ),
      );
      await tester.pumpAndSettle();
      expect(
        find.textContaining('the browser lets this site keep 50 MB more'),
        findsOneWidget,
      );
      expect(find.textContaining('storage-quota:'), findsNothing);
    },
  );

  testWidgets(
    'an example streams token by token, and the stop button cancels the worker\'s run',
    (tester) async {
      final (controller, engine) = await _open(tester);
      await tester.tap(find.text('Load model (141 MB)'));
      engine.loading!.complete(TextEngineReply.fromReply(_reply()));
      await tester.pumpAndSettle();
      await tester.tap(find.text('What is the capital of France?'));
      await tester.pump();
      expect(engine.asked.single.temperature, 0.7);
      engine.running!.add(
        textEventOf(<String, Object?>{'done': false, 'text': 'The capital'})!,
      );
      await tester.pump();
      expect(
        find.textContaining('The capital', findRichText: true),
        findsWidgets,
      );
      controller.stop();
      expect(engine.cancels, 1);
      engine.stream(<Map<String, Object?>>[
        <String, Object?>{'done': false, 'text': ' is'},
        <String, Object?>{
          'ok': true,
          'done': true,
          'stop_reason': 'cancelled',
          'completion_tokens': 3,
        },
      ]);
      await tester.pumpAndSettle();
      expect(controller.busy, isFalse);
      expect(controller.messages.last.text, 'The capital is');
    },
  );

  testWidgets(
    "a JSON schema goes to the browser's worker, which answers within it",
    (tester) async {
      final (controller, engine) = await _open(tester);
      await tester.tap(find.text('Load model (141 MB)'));
      engine.loading!.complete(TextEngineReply.fromReply(_reply()));
      await tester.pumpAndSettle();
      controller
        ..updateSettings(
          controller.settings.copyWith(jsonSchema: '{"enum":[7]}'),
        )
        ..send('Give me JSON');
      await tester.pump();
      expect(engine.asked.single.jsonSchema, '{"enum":[7]}');
      engine.stream(<Map<String, Object?>>[
        <String, Object?>{'done': false, 'text': '7'},
        <String, Object?>{'ok': true, 'done': true, 'stop_reason': 'stop'},
      ]);
      await tester.pumpAndSettle();
      expect(controller.failure, isNull);
      expect(controller.messages.last.text, '7');
    },
  );

  testWidgets('the picker offers SmolLM2 first and plans Qwen3 once picked', (
    tester,
  ) async {
    final (controller, engine) = await _open(tester);
    expect(find.text('SmolLM2-135M'), findsOneWidget);
    await tester.tap(find.text('Qwen3-0.6B'));
    await tester.pumpAndSettle();
    expect(controller.settings.browserModel, 'qwen3_0_6b');
    expect(engine.models, <String?>['smollm2_135m_instruct_web', 'qwen3_0_6b']);
    expect(find.textContaining('answers in English only'), findsNothing);
  });

  testWidgets('little memory warns but still offers the load', (tester) async {
    await _open(tester, planned: _reply(memory: 2));
    expect(find.textContaining('reports 2.0 GB of memory'), findsOneWidget);
    expect(find.text('Load model (141 MB)'), findsOneWidget);
  });

  testWidgets('a failed SHA-256 check is named as one, and deleted', (
    tester,
  ) async {
    final (_, engine) = await _open(tester);
    await tester.tap(find.text('Load model (141 MB)'));
    await tester.pump();
    engine.loading!.complete(
      const TextEngineReply.refused(
        'model-hash-mismatch',
        'http://x/m.onnx: 10 bytes',
      ),
    );
    await tester.pumpAndSettle();
    expect(
      find.text(
        'The download failed its SHA-256 check and was deleted: http://x/m.onnx: 10 bytes',
      ),
      findsOneWidget,
    );
  });

  testWidgets('a plan that is refused can be asked again', (tester) async {
    tester.view.physicalSize = const Size(1280, 1000);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final engines = <_FakeEngine>[];
    final controller = AiPlaygroundController(
      client: _BrowserClient(
        BrowserTextModel(
          createEngine: () {
            engines.add(engines.isEmpty ? _RefusedPlan() : _FakeEngine());
            return engines.last;
          },
        ),
      ),
    )..updateSettings(const PlaygroundSettings.browser());
    await tester.pumpWidget(
      _localized(AiPlaygroundView(controller: controller)),
    );
    await tester.pumpAndSettle();
    expect(
      find.text(
        'The browser model is unavailable: the inference worker did not start',
      ),
      findsOneWidget,
    );
    expect(find.text('worker-failed: Failed to fetch'), findsOneWidget);
    expect(find.textContaining('Load model ('), findsNothing);
    await tester.tap(find.text('Try again'));
    await tester.pumpAndSettle();
    expect((engines.length, engines.first.disposed), (2, true));
    expect(find.text('Load model (141 MB)'), findsOneWidget);
    expect(find.text('worker-failed: Failed to fetch'), findsNothing);
  });

  testWidgets(
    'the loaded model stands in the start, later in the settings, and a new conversation brings it back',
    (tester) async {
      final (controller, engine) = await _open(tester);
      final ready = find.textContaining('Model loaded and checked');
      final again = find.text('New conversation');
      await tester.tap(find.text('Load model (141 MB)'));
      engine.loading!.complete(TextEngineReply.fromReply(_reply()));
      await tester.pumpAndSettle();
      expect(ready, findsOneWidget);
      expect(again, findsNothing);
      await tester.enterText(find.byType(TextField).first, 'hi');
      await tester.pump();
      await tester.tap(find.byTooltip('Send'));
      await tester.pump();
      engine.stream(<Map<String, Object?>>[
        <String, Object?>{'done': false, 'text': 'Hello'},
        <String, Object?>{'ok': true, 'done': true, 'stop_reason': 'stop'},
      ]);
      await tester.pumpAndSettle();
      expect(controller.messages.last.text, 'Hello');
      expect(ready, findsNothing);
      await tester.tap(find.text('Model and settings'));
      await tester.pumpAndSettle();
      expect(ready, findsOneWidget);
      await tester.tap(again);
      await tester.pumpAndSettle();
      expect(controller.messages, isEmpty);
      expect(ready, findsOneWidget, reason: 'in the start, not twice');
      expect(find.text('What is the capital of France?'), findsOneWidget);
    },
  );

  testWidgets('any other failed load is named with its code', (tester) async {
    final (_, engine) = await _open(tester);
    await tester.tap(find.text('Load model (141 MB)'));
    await tester.pump();
    engine.loading!.complete(
      const TextEngineReply.refused('model-missing', 'no such model'),
    );
    await tester.pumpAndSettle();
    expect(
      find.text(
        'The browser model is unavailable: the model is not published here',
      ),
      findsOneWidget,
    );
    expect(find.text('model-missing: no such model'), findsOneWidget);
    expect(find.text('Load model (141 MB)'), findsOneWidget);
  });

  test('the agent endpoint goes to the hub as JSON, with a key only when it has one', () {
    expect(
      agentEndpointJson((url: 'http://lan:8080', model: 'm', apiKey: null)),
      <String, Object?>{'url': 'http://lan:8080', 'model': 'm'},
    );
    expect(
      agentEndpointJson((url: 'u', model: 'm', apiKey: 'k')),
      <String, Object?>{'url': 'u', 'model': 'm', 'apiKey': 'k'},
    );
  });
}
