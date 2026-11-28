// The browser's text model in the AI Playground against a fake engine: plan on sight, load on click, stream, stop and refusals.
@TestOn('vm')
library;

import 'package:anthology/material_compatibility.dart';

import 'dart:async';

import 'package:anthology/l10n/anthology_localizations.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:omni_accelerant/Pages/AiPlaygroundPage/ai_playground_controller.dart';
import 'package:omni_accelerant/Pages/AiPlaygroundPage/ai_playground_page.dart';
import 'package:omni_accelerant/Pages/AiPlaygroundPage/browser_text_model.dart';
import 'package:omni_accelerant/Pages/AiPlaygroundPage/playground_settings.dart';
import 'package:omni_accelerant/Pages/AiPlaygroundPage/text_client.dart';
import 'package:omni_accelerant/l10n/app_localizations.dart';
import 'package:omni_accelerant/src/inference/text_engine.dart';
import 'package:omni_accelerant/src/rust/api/text.dart';

/// The worker's planText answer: 141 MB on JSPI's WebGPU, or on the CPU build.
Map<String, Object?> _reply({
  bool gpu = true,
  double? memory = 8,
  bool ios = false,
}) => <String, Object?>{
  'ok': true,
  'provenance': <String, Object?>{
    'build': gpu ? 'jspi' : 'cpu',
    'provider': gpu ? 'webgpu' : 'wasm',
    'reason': gpu ? 'jspi-webgpu' : 'no-adapter',
  },
  'text': <String, Object?>{
    'name': 'smollm2_135m_instruct_web',
    'bytes': 140800000,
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
  final List<TextOptions> asked = <TextOptions>[];
  StreamController<TextEvent>? running;
  Completer<TextEngineReply>? loading;
  int cancels = 0;
  bool disposed = false;

  @override
  Future<TextEngineReply> plan(BrowserTextBackend backend) async {
    plans.add(backend);
    return TextEngineReply.fromReply(planned ?? _reply());
  }

  @override
  Future<TextEngineReply> load(
    BrowserTextBackend backend,
    void Function(int bytes, int total) onProgress,
  ) {
    loads.add(backend);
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
  void dispose() => disposed = true;

  void stream(List<Map<String, Object?>> replies) {
    for (final reply in replies) {
      final event = textEventOf(reply);
      if (event != null) running!.add(event);
    }
    unawaited(running!.close());
  }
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
    expect(textFailureKindOf('Template'), TextFailureKind.chatTemplateFailed);
    expect(
      textFailureKindOf('model-hash-mismatch'),
      TextFailureKind.modelLoadFailed,
    );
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

  test('settings keep top_p, top_k and the browser backend across a save', () {
    final saved = const PlaygroundSettings.browser().copyWith(
      topK: 20,
      browserBackend: BrowserTextBackend.cpu,
    );
    final back = PlaygroundSettings.fromJson(saved.toJson());
    expect(
      (back.topP, back.topK, back.browserBackend),
      (0.9, 20, BrowserTextBackend.cpu),
    );
    expect(
      () => PlaygroundSettings.fromJson(<String, Object?>{
        'browserBackend': 'npu',
      }),
      throwsFormatException,
    );
  });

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
      expect(
        find.textContaining('smollm2_135m_instruct_web: 141 MB'),
        findsOneWidget,
      );
      expect(find.text('Runs on WebGPU (jspi)'), findsOneWidget);
      expect(
        find.text('Load the model before you send a message.'),
        findsOneWidget,
      );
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

  testWidgets('a JSON schema is refused visibly in the browser', (
    tester,
  ) async {
    final (controller, engine) = await _open(tester);
    await tester.tap(find.text('Load model (141 MB)'));
    engine.loading!.complete(TextEngineReply.fromReply(_reply()));
    await tester.pumpAndSettle();
    controller
      ..updateSettings(
        controller.settings.copyWith(jsonSchema: '{"type":"object"}'),
      )
      ..send('Give me JSON');
    await tester.pump();
    engine.stream(<Map<String, Object?>>[
      <String, Object?>{
        'ok': false,
        'done': true,
        'error': <String, Object?>{
          'code': 'json_schema_unsupported',
          'message': 'the browser has no grammar engine',
        },
      },
    ]);
    await tester.pumpAndSettle();
    expect(find.textContaining('cannot keep to a JSON schema'), findsOneWidget);
    expect(
      find.textContaining('the browser has no grammar engine'),
      findsOneWidget,
    );
  });

  testWidgets('little memory warns but still offers the load', (tester) async {
    await _open(tester, planned: _reply(memory: 2));
    expect(find.textContaining('reports 2.0 GB of memory'), findsOneWidget);
    expect(find.text('Load model (141 MB)'), findsOneWidget);
  });
}
