// The Assistant against a fake backend, and its bridge client against a mocked Rust core.
@TestOn('vm')
library;

import 'package:anthology/material_compatibility.dart';

import 'dart:async';

import 'package:anthology/Pages/Footer/default_footer_config.dart';
import 'package:anthology/Pages/Footer/footer.dart';
import 'package:anthology/Pages/Home/default_home_config.dart';
import 'package:anthology/Widgets/Chat/chat_entry.dart';
import 'package:anthology/Widgets/Chat/chat_input.dart';
import 'package:anthology/app_attributes.dart';
import 'package:anthology/app_settings.dart';
import 'package:anthology/constants.dart';
import 'package:anthology/user_settings.dart';
import 'package:anthology/l10n/anthology_localizations.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_rust_bridge/flutter_rust_bridge.dart'
    show AnyhowException;
import 'package:flutter_test/flutter_test.dart';
import 'package:omni_accelerant/Pages/AiPlaygroundPage/ai_playground_controller.dart';
import 'package:omni_accelerant/Pages/AiPlaygroundPage/browser_text_model.dart';
import 'package:omni_accelerant/Pages/AiPlaygroundPage/ai_playground_page.dart';
import 'package:omni_accelerant/Pages/AiPlaygroundPage/playground_settings.dart';
import 'package:omni_accelerant/Pages/AiPlaygroundPage/text_client.dart';
import 'package:omni_accelerant/Pages/omni_screen_configurations.dart';
import 'package:omni_accelerant/l10n/app_localizations.dart';
import 'package:omni_accelerant/src/rust/api/onnx.dart';
import 'package:omni_accelerant/src/rust/api/text.dart';
import 'package:omni_accelerant/src/rust/frb_generated.dart';
import 'package:omni_accelerant/app_target.dart';
import 'package:omni_accelerant/src/profiling/profiling_recorder.dart';

const TextEvent _done = TextEvent(
  toolCalls: <TextToolCall>[],
  kind: TextEventKind.done,
  finishReason: TextFinishReason.stop,
  promptTokens: 9,
  completionTokens: 3,
  timeToFirstTokenMs: 40,
  decodeTokensPerSecond: 150,
);

/// Answers every message with the pieces it holds, recording what it was asked.
class _FakeClient implements TextClient {
  _FakeClient({this.local = false});

  final bool local;
  final List<List<TextMessage>> asked = <List<TextMessage>>[];
  StreamController<TextEvent>? running;
  int cancels = 0;

  @override
  bool get localAvailable => local;

  @override
  BrowserTextModel? get browser => null;

  @override
  Stream<TextEvent> generate(
    PlaygroundSettings settings,
    List<TextMessage> messages,
  ) {
    asked.add(messages);
    running = StreamController<TextEvent>();
    return running!.stream;
  }

  @override
  void cancel() => cancels++;

  void answer(List<String> pieces, [TextEvent done = _done]) {
    for (final piece in pieces) {
      running!.add(
        TextEvent(
          toolCalls: const <TextToolCall>[],
          kind: TextEventKind.piece,
          text: piece,
        ),
      );
    }
    running!
      ..add(done)
      ..close();
  }
}

/// The Rust core, recording the text calls the client makes.
class _FakeRustApi extends Fake implements RustLibApi {
  TextSource? source;
  List<TextMessage>? messages;
  TextOptions? options;
  int cancels = 0;

  int probes = 0;

  @override
  bool crateApiTextTextLocalAvailable() => true;

  /// A host where CUDA is registered but has no driver.
  @override
  Future<List<InferenceDevice>> crateApiOnnxInferenceDevices() async {
    probes++;
    return const <InferenceDevice>[
      InferenceDevice(name: 'cpu', kind: 'cpu', loads: true),
      InferenceDevice(
        name: 'cuda',
        kind: 'gpu',
        loads: false,
        reason: 'no CUDA driver',
      ),
      InferenceDevice(name: 'directml', kind: 'gpu', loads: true),
    ];
  }

  @override
  Future<List<String>> crateApiTextTextProviders() async => const <String>[
    'cpu',
    'dml',
  ];

  @override
  Stream<TextEvent> crateApiTextTextGenerate({
    required TextSource source,
    required List<TextMessage> messages,
    required TextOptions options,
  }) {
    this.source = source;
    this.messages = messages;
    this.options = options;
    return Stream<TextEvent>.fromIterable(<TextEvent>[_done]);
  }

  @override
  void crateApiTextTextCancel() => cancels++;

  /// A core without probes, as in a release.
  @override
  String crateApiProfilingProfilingMarker() => '';
}

const PlaygroundSettings _server = PlaygroundSettings(
  baseUrl: 'http://e',
  model: 'm',
);

Widget _localized(Widget child) => MaterialApp(
  builder: anthologyMaterialBuilder,
  localizationsDelegates: <LocalizationsDelegate<dynamic>>[
    AppLocalizations.delegate,
    ...anthologyLocalizationsDelegates,
    AnthologyLocalizations.delegate,
  ],
  supportedLocales: AppLocalizations.supportedLocales,
  home: Scaffold(body: child),
);

/// The page in the app's frame, footer off, as the device page's suite builds it.
Widget _page(AiPlaygroundController controller) {
  final userSettings = UserSettings(
    socialMediaLinksConfig: const {},
    businessEmail: 'test@example.com',
    myQuotation: '',
    firstName: 'Jane',
    lastName: 'Doe',
    aboutMeFileDe: 'about_de.md',
    aboutMeFileEn: 'about_en.md',
    assetPathImgOfMe: 'me.jpg',
  );
  final footerConfig = DefaultFooterConfig();
  final appAttributes = AppAttributes(
    footerConfig: footerConfig,
    homeConfig: DefaultHomeConfig(),
    appSettings: AppSettings(
      appNameDe: 'OmniAccelerANT',
      appNameEn: 'OmniAccelerANT',
      appTitleDe: 'OmniAccelerANT',
      appTitleEn: 'OmniAccelerANT',
      disableFooter: true,
    ),
    userSettings: userSettings,
    screenConfigurations: OmniScreenConfigurations(target: AppTarget.desktop),
    railAnimation: CurvedAnimation(
      parent: kAlwaysCompleteAnimation,
      curve: Curves.linear,
    ),
    showMediumSizeLayout: false,
    showLargeSizeLayout: false,
    colorSelected: ColorSeed.baseColor,
    useLightMode: true,
  );
  return _localized(
    AiPlaygroundPage(
      appAttributes: appAttributes,
      footer: Footer(
        footerPagesConfigs: const [],
        userSettings: userSettings,
        footerConfig: footerConfig,
      ),
      controller: controller,
    ),
  );
}

Future<void> _openSettings(
  WidgetTester tester,
  AiPlaygroundController controller,
) async {
  tester.view.physicalSize = const Size(1280, 2400);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(
    _localized(
      SingleChildScrollView(child: AiPlaygroundView(controller: controller)),
    ),
  );
  await tester.tap(find.text('Model and settings'));
  await tester.pumpAndSettle();
  // The sampling knobs sit under a collapsed Advanced.
  await tester.tap(find.text('Advanced'));
  await tester.pumpAndSettle();
}

Finder _field(String label) => find.widgetWithText(TextFormField, label);

void main() {
  final rust = _FakeRustApi();
  setUpAll(() => RustLib.initMock(api: rust));

  test(
    'an answer streams into the conversation and ends with its figures',
    () async {
      final client = _FakeClient();
      final playground = AiPlaygroundController(client: client);
      playground.send('Capital of France?');
      expect(playground.busy, isTrue);
      expect(playground.messages.last.streaming, isTrue);
      client.answer(<String>['The capital', ' is Paris.']);
      await pumpEventQueue();
      final answer = playground.messages.last;
      expect(answer.text, 'The capital is Paris.');
      expect(answer.streaming, isFalse);
      expect(answer.figures!.completionTokens, 3);
      expect(answer.figures!.finish, ChatFinish.stop);
      expect(playground.busy, isFalse);
    },
  );

  test(
    'each message carries the system prompt and the conversation before it',
    () async {
      final client = _FakeClient();
      final playground = AiPlaygroundController(client: client)
        ..updateSettings(const PlaygroundSettings(systemPrompt: 'Be brief.'));
      playground.send('first');
      client.answer(<String>['one']);
      await pumpEventQueue();
      playground.send('second');
      expect(client.asked.last.map((m) => '${m.role}:${m.content}'), <String>[
        'system:Be brief.',
        'user:first',
        'assistant:one',
        'user:second',
      ]);
    },
  );

  test(
    'a send while an answer runs waits, and stop cancels the running one',
    () async {
      final client = _FakeClient();
      final playground = AiPlaygroundController(client: client);
      playground.send('a');
      playground.send('b');
      expect(client.asked, hasLength(1));
      playground.stop();
      expect(client.cancels, 1);
      client.answer(
        <String>['x'],
        const TextEvent(
          toolCalls: <TextToolCall>[],
          kind: TextEventKind.done,
          finishReason: TextFinishReason.cancelled,
        ),
      );
      await pumpEventQueue();
      expect(playground.messages.last.figures!.finish, ChatFinish.cancelled);
    },
  );

  test('a failure shows its error and drops the empty answer', () async {
    final client = _FakeClient();
    final playground = AiPlaygroundController(client: client);
    playground.send('a');
    client.running!
      ..addError('the endpoint answered HTTP 404')
      ..close();
    await pumpEventQueue();
    expect(playground.error, contains('HTTP 404'));
    expect(playground.messages.map((m) => m.role), <ChatRole>[ChatRole.user]);
    expect(playground.busy, isFalse);
  });

  test('a failed event keeps its typed failure for the page', () async {
    final client = _FakeClient();
    final playground = AiPlaygroundController(client: client);
    playground.send('a');
    const failure = TextFailure(
      kind: TextFailureKind.modelLoadFailed,
      message: 'no model in /models/x',
    );
    client.running!
      ..add(
        const TextEvent(
          toolCalls: <TextToolCall>[],
          kind: TextEventKind.failed,
          failure: failure,
        ),
      )
      ..close();
    await pumpEventQueue();
    expect((playground.failure, playground.error), (failure, null));
    expect(playground.messages.map((m) => m.role), <ChatRole>[ChatRole.user]);
    expect(playground.busy, isFalse);
  });

  test('white space around a thought is no answer, and a stop with nothing running does nothing', () async {
    final client = _FakeClient();
    final playground = AiPlaygroundController(client: client)..stop();
    expect(client.cancels, 0);
    playground.send('a');
    client.answer(
      <String>['\n\n'],
      const TextEvent(
        toolCalls: <TextToolCall>[],
        kind: TextEventKind.failed,
        failure: TextFailure(
          kind: TextFailureKind.noAnswer,
          message: 'the model gave no answer (finish_reason stop)',
        ),
      ),
    );
    await pumpEventQueue();
    expect(playground.failure!.kind, TextFailureKind.noAnswer);
    expect(playground.messages.map((m) => m.role), <ChatRole>[ChatRole.user]);
  });

  test('a panic the bridge streams keeps its message', () async {
    final client = _FakeClient();
    final playground = AiPlaygroundController(client: client);
    playground.send('a');
    client.running!
      ..addError(AnyhowException('poisoned'))
      ..close();
    await pumpEventQueue();
    expect((playground.failure, playground.error), (null, 'poisoned'));
  });

  test('the bridge client hands the settings to the Rust core', () async {
    final client = DefaultTextClient();
    expect(client.localAvailable, isTrue);
    const settings = PlaygroundSettings(
      kind: PlaygroundSourceKind.local,
      modelDir: '/models/smollm2',
      provider: 'dml',
      maxNewTokens: 64,
    );
    await client.generate(settings, <TextMessage>[
      const TextMessage(
        toolCalls: <TextToolCall>[],
        role: 'user',
        content: 'hi',
      ),
    ]).toList();
    expect(
      (rust.source!.modelDir, rust.source!.provider, rust.source!.baseUrl),
      ('/models/smollm2', 'dml', null),
    );
    expect(rust.options!.maxNewTokens, 64);
    expect(rust.messages!.single.content, 'hi');
    client.cancel();
    expect(rust.cancels, 1);
    final endpoint = _server.source();
    expect(
      (endpoint.baseUrl, endpoint.model, endpoint.apiKey, endpoint.modelDir),
      ('http://e', 'm', null, null),
    );
  });

  testWidgets('the view sends a typed message and shows the streamed answer', (
    tester,
  ) async {
    final client = _FakeClient();
    final playground = AiPlaygroundController(client: client)
      ..updateSettings(_server);
    await tester.pumpWidget(
      MaterialApp(
        builder: anthologyMaterialBuilder,
        localizationsDelegates: <LocalizationsDelegate<dynamic>>[
          AppLocalizations.delegate,
          ...anthologyLocalizationsDelegates,
          AnthologyLocalizations.delegate,
        ],
        supportedLocales: AppLocalizations.supportedLocales,
        home: Scaffold(
          body: SingleChildScrollView(
            child: AiPlaygroundView(controller: playground),
          ),
        ),
      ),
    );
    await tester.enterText(find.byType(TextField).last, 'Capital of France?');
    await tester.ensureVisible(find.byTooltip('Send'));
    await tester.pump();
    await tester.tap(find.byTooltip('Send'));
    await tester.pump();
    client.answer(<String>['Paris.']);
    await tester.pumpAndSettle();
    expect(find.textContaining('Paris.', findRichText: true), findsOneWidget);
    expect(find.textContaining('3 tokens'), findsOneWidget);
  });

  test('a finished answer is a span of a running recording', () async {
    TestWidgetsFlutterBinding.ensureInitialized();
    ProfilingRecorder.instance.start();
    addTearDown(ProfilingRecorder.instance.stop);
    final client = _FakeClient();
    final controller = AiPlaygroundController(client: client);
    addTearDown(controller.dispose);

    controller.send('Where is the capital?');
    client.answer(<String>['Paris.']);
    await pumpEventQueue();

    final ProfileSpan span = ProfilingRecorder.instance.spans.singleWhere(
      (ProfileSpan span) => span.step == ProfileStep.answer,
    );
    expect(span.args, <String, num>{
      'time_to_first_token_ms': 40,
      'tokens': 3,
      'tokens_per_second': 150,
    });
  });

  for (final (who, settings, sent)
      in const <(String, PlaygroundSettings, String)>[
        (
          'Qwen3 on this device answers without thinking first',
          PlaygroundSettings(
            kind: PlaygroundSourceKind.local,
            modelDir: '/m/qwen3_0_6b-cpu',
          ),
          '/no_think Und von Italien?',
        ),
        (
          'SmolLM2, which knows no such switch, gets the bare question',
          PlaygroundSettings(
            kind: PlaygroundSourceKind.local,
            modelDir: '/m/smollm2_135m_instruct-cpu',
          ),
          'Und von Italien?',
        ),
        (
          "a server's Qwen3 thinks as its owner set it",
          PlaygroundSettings(
            baseUrl: 'http://lan:11434',
            model: 'qwen3_0_6b-cpu',
          ),
          'Und von Italien?',
        ),
      ]) {
    test(who, () async {
      final client = _FakeClient(local: true);
      final controller = AiPlaygroundController(client: client)
        ..updateSettings(settings);
      addTearDown(controller.dispose);
      controller.send('Hauptstadt von Frankreich?');
      client.answer(<String>['Paris.']);
      await pumpEventQueue();
      controller.send('Und von Italien?');
      expect(client.asked.last.map((m) => m.content), <String>[
        'Hauptstadt von Frankreich?',
        'Paris.',
        sent,
      ]);
      expect(controller.messages[2].text, 'Und von Italien?');
    });
  }

  test('the figures carry the thinking count, and none is zero', () {
    const thought = TextEvent(
      toolCalls: <TextToolCall>[],
      kind: TextEventKind.done,
      finishReason: TextFinishReason.stop,
      completionTokens: 3,
      thinkingChars: 120,
    );
    expect(figuresOf(thought).thinkingChars, 120);
    expect(figuresOf(_done).thinkingChars, 0);
  });

  test('settings copy every field and map onto the bridge', () {
    final settings = const PlaygroundSettings().copyWith(
      kind: PlaygroundSourceKind.local,
      modelDir: '/m',
      provider: 'cuda',
      baseUrl: 'http://lan:11434',
      model: 'qwen',
      apiKey: 'k',
      systemPrompt: 's',
      maxNewTokens: 9,
      temperature: 0.5,
    );
    expect(
      (
        settings.baseUrl,
        settings.model,
        settings.apiKey,
        settings.systemPrompt,
      ),
      ('http://lan:11434', 'qwen', 'k', 's'),
    );
    final source = settings.source();
    expect(
      (source.modelDir, source.provider, source.baseUrl),
      ('/m', 'cuda', null),
    );
    final endpoint = settings
        .copyWith(kind: PlaygroundSourceKind.endpoint)
        .source();
    expect(
      (endpoint.baseUrl, endpoint.model, endpoint.apiKey),
      ('http://lan:11434', 'qwen', 'k'),
    );
    final options = settings.options();
    expect(
      (options.maxNewTokens, options.temperature, options.topP, options.topK),
      (9, 0.5, 1.0, 50),
    );
    expect((options.seed, options.jsonSchema), (null, null));
    expect(options.stop, isEmpty);
    final shaped = settings
        .copyWith(seed: 11, jsonSchema: '{"type":"object"}', stop: ['END'])
        .options();
    expect((shaped.seed, shaped.jsonSchema), (11, '{"type":"object"}'));
    expect(shaped.stop, <String>['END']);
    expect(settings.copyWith(seed: 11, clearSeed: true).options().seed, isNull);
  });

  testWidgets('the endpoint fields set the next request', (tester) async {
    final playground = AiPlaygroundController(client: _FakeClient());
    await _openSettings(tester, playground);
    final address = _field('Address of the server');
    for (final typed in <String>['http://me:secret@lan:11434', 'my server']) {
      await tester.enterText(address, typed);
      await tester.pump();
      expect(playground.settings.baseUrl, isEmpty, reason: typed);
      expect(
        find.textContaining("This is not a server's address."),
        findsOneWidget,
      );
    }
    await tester.enterText(address, ' lan:11434/v1 ');
    await tester.pump();
    expect(
      find.textContaining("This is not a server's address."),
      findsNothing,
    );
    await tester.enterText(_field('Model'), 'qwen3:4b');
    await tester.enterText(_field('API key'), 'secret');
    await tester.enterText(_field('System prompt'), 'Answer in German.');
    await tester.enterText(_field('Maximum new tokens'), '64');
    await tester.enterText(_field('Maximum new tokens'), 'many');
    await tester.drag(find.byType(Slider).first, const Offset(200, 0));
    await tester.pump();
    final s = playground.settings;
    expect(
      (s.baseUrl, s.model, s.apiKey, s.systemPrompt, s.maxNewTokens),
      ('http://lan:11434', 'qwen3:4b', 'secret', 'Answer in German.', 64),
    );
    expect(s.temperature, greaterThan(0));
    expect(
      find.textContaining('No language model runs on this device yet'),
      findsOneWidget,
    );
  });

  testWidgets(
    'where GenAI loads, the local source takes a provider and no typed directory',
    (tester) async {
      final playground = AiPlaygroundController(
        client: _FakeClient(local: true),
      )..updateSettings(_server.copyWith(modelDir: '/m/smol'));
      await _openSettings(tester, playground);
      expect(
        find.textContaining('No language model runs on this device yet'),
        findsNothing,
      );
      await tester.tap(find.text('This device'));
      await tester.pumpAndSettle();
      expect(find.text('GenAI model directory'), findsNothing);
      expect(rust.probes, 1, reason: 'the form probes once it shows');
      (String?, String?) answers() {
        final words = find.byKey(const ValueKey('textProvider'));
        return (
          tester.widget<Text>(words).data,
          tester
              .widget<Tooltip>(
                find.ancestor(of: words, matching: find.byType(Tooltip)),
              )
              .message,
        );
      }

      expect(answers(), ('smol on this device', 'genai on cpu'));
      await tester.tap(find.text('CPU'));
      await tester.pumpAndSettle();
      // CUDA is registered but cannot load here, so it is not offered.
      expect(find.text('CUDA'), findsNothing);
      await tester.tap(find.text('DirectML').last);
      await tester.pumpAndSettle();
      final s = playground.settings;
      expect(
        (s.kind, s.modelDir, s.provider),
        (PlaygroundSourceKind.local, '/m/smol', 'dml'),
      );
      expect(answers(), ('smol on this device', 'genai on dml'));
    },
  );

  testWidgets(
    'the page shows a failure above the chat and clears the conversation',
    (tester) async {
      tester.view.physicalSize = const Size(1280, 2400);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      final client = _FakeClient();
      final playground = AiPlaygroundController(client: client);
      await tester.pumpWidget(_page(playground));
      expect(find.text('Assistant'), findsOneWidget);
      playground.send('hi');
      client.running!
        ..addError('the endpoint is unreachable')
        ..close();
      await tester.pumpAndSettle();
      expect(
        find.textContaining('The model failed: the endpoint is unreachable'),
        findsOneWidget,
      );
      await tester.tap(find.text('New conversation'));
      await tester.pumpAndSettle();
      expect(playground.messages, isEmpty);
      expect(find.textContaining('The model failed'), findsNothing);
    },
  );

  testWidgets('a failed message does not take the field from the next one', (
    tester,
  ) async {
    final client = _FakeClient();
    final playground = AiPlaygroundController(client: client)
      ..updateSettings(_server);
    await tester.pumpWidget(_page(playground));
    final Finder typed = find.descendant(
      of: find.byType(ChatInput),
      matching: find.byType(EditableText),
    );
    await tester.enterText(typed, 'half a que');
    final EditableTextState field = tester.state(typed);
    // The notice above and the button below come in one frame.
    playground.send('first');
    client.running!.addError('the endpoint is unreachable');
    await tester.idle();
    await tester.pump();
    expect(find.textContaining('The model failed'), findsOneWidget);
    expect(find.text('New conversation'), findsOneWidget);
    expect(tester.state(typed), same(field));
    expect(field.widget.focusNode.hasPrimaryFocus, isTrue);
    expect(field.textEditingValue.text, 'half a que');
  });

  for (final (kind, message, sentence) in <(TextFailureKind, String, String)>[
    (
      TextFailureKind.noAnswer,
      'the model gave no answer (finish_reason stop)',
      'The model gave no answer;',
    ),
    (
      TextFailureKind.endpointStatus,
      'the endpoint answered HTTP 503: the model is loading',
      'The server did not answer properly;',
    ),
  ]) {
    testWidgets(
      'the page words ${kind.name}, with its reason under the sentence',
      (tester) async {
        tester.view.physicalSize = const Size(1280, 2400);
        tester.view.devicePixelRatio = 1;
        addTearDown(tester.view.reset);
        final client = _FakeClient();
        final playground = AiPlaygroundController(client: client);
        await tester.pumpWidget(_page(playground));
        playground.send('hi');
        client.answer(
          const <String>[],
          TextEvent(
            toolCalls: const <TextToolCall>[],
            kind: TextEventKind.failed,
            failure: TextFailure(kind: kind, message: message),
          ),
        );
        await tester.pumpAndSettle();
        expect(find.textContaining(sentence), findsOneWidget);
        expect(find.textContaining(message), findsOneWidget);
      },
    );
  }

  testWidgets('an empty thought shows no thinking to open', (tester) async {
    final client = _FakeClient();
    final playground = AiPlaygroundController(client: client);
    await tester.pumpWidget(_page(playground));
    playground.send('hi');
    client.answer(
      <String>['Paris.'],
      const TextEvent(
        toolCalls: <TextToolCall>[],
        kind: TextEventKind.done,
        finishReason: TextFinishReason.stop,
        completionTokens: 3,
        thinkingChars: 17,
        thinking: '\n\n',
      ),
    );
    await tester.pumpAndSettle();
    expect(find.textContaining('3 tokens'), findsOneWidget);
    expect(find.text("The model's thinking"), findsNothing);
    expect(find.textContaining('17'), findsNothing);
  });

  testWidgets(
    'the reasoning of a thinking model is one tap away, under its answer',
    (tester) async {
      tester.view.physicalSize = const Size(1280, 2400);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      final client = _FakeClient();
      final playground = AiPlaygroundController(client: client);
      await tester.pumpWidget(_page(playground));
      playground.send('hi');
      client.answer(
        <String>['Paris.'],
        const TextEvent(
          toolCalls: <TextToolCall>[],
          kind: TextEventKind.done,
          finishReason: TextFinishReason.stop,
          completionTokens: 3,
          thinkingChars: 9,
          thinking: 'Capital?',
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('Capital?'), findsNothing);
      await tester.tap(find.text("The model's thinking"));
      await tester.pumpAndSettle();
      expect(find.text('Capital?'), findsOneWidget);
    },
  );
}
