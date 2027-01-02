// The native model download panel and its store against a mocked Rust core.
@TestOn('vm')
library;

import 'dart:async';
import 'dart:io';

import 'package:anthology/Testing/real_fonts.dart';
import 'package:anthology/l10n/anthology_localizations.dart';
import 'package:anthology/material_compatibility.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_rust_bridge/flutter_rust_bridge.dart'
    show AnyhowException;
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:omni_accelerant/Pages/AiPlaygroundPage/agent/agent_panel.dart';
import 'package:omni_accelerant/Pages/AiPlaygroundPage/agent/agent_session.dart';
import 'package:omni_accelerant/Pages/AiPlaygroundPage/ai_page_frame.dart';
import 'package:omni_accelerant/Pages/AiPlaygroundPage/ai_playground_controller.dart';
import 'package:omni_accelerant/Pages/AiPlaygroundPage/ai_playground_page.dart';
import 'package:omni_accelerant/Pages/AiPlaygroundPage/ai_start.dart';
import 'package:omni_accelerant/Pages/AiPlaygroundPage/browser_text_model.dart';
import 'package:omni_accelerant/Pages/AiPlaygroundPage/language_models.dart';
import 'package:omni_accelerant/Pages/AiPlaygroundPage/native_model_panel.dart';
import 'package:omni_accelerant/Pages/AiPlaygroundPage/native_model_store.dart';
import 'package:omni_accelerant/Pages/AiPlaygroundPage/playground_settings.dart';
import 'package:omni_accelerant/Pages/AiPlaygroundPage/playground_settings_store.dart';
import 'package:omni_accelerant/Pages/AiPlaygroundPage/text_client.dart';
import 'package:omni_accelerant/l10n/app_localizations.dart';
import 'package:omni_accelerant/l10n/app_localizations_en.dart';
import 'package:omni_accelerant/src/rust/api/agent.dart';
import 'package:omni_accelerant/src/rust/api/text.dart';
import 'package:omni_accelerant/src/rust/api/text_models.dart';
import 'package:omni_accelerant/src/rust/frb_generated.dart';

import 'support/no_agent_acts.dart';
import 'support/scrolled_page.dart';

const TextModelEntry _smol = TextModelEntry(
  name: 'smollm2',
  file: 'smollm2.tar.xz',
  sha256: 'ab',
  url: 'https://example.invalid/smollm2.tar.xz',
);
const TextModelEntry _tiny = TextModelEntry(
  name: 'tiny',
  file: 'tiny.tar.xz',
  sha256: 'cd',
  url: 'https://example.invalid/tiny.tar.xz',
);

/// The known downloads by SHA-256; `tiny`'s is not among them.
const Map<String, int> _bytes = <String, int>{
  'ab': 270000000,
  '02': 270000000,
  '03': 540000000,
};

/// The core's download surface: a catalog, what is unpacked and one download stream the test drives.
class _Models extends Fake implements RustLibApi {
  List<TextModelEntry> catalog = const <TextModelEntry>[_smol];
  Map<String, String> installed = <String, String>{};
  int sizeRequests = 0;
  StreamController<TextModelEvent>? running;
  String? root;
  String? requested;
  int cancels = 0;

  @override
  List<TextModelEntry> crateApiTextModelsTextModelCatalog() => catalog;

  @override
  String? crateApiTextModelsTextModelInstalled({
    required TextModelEntry entry,
    required String root,
  }) => installed[entry.file];

  @override
  Future<BigInt?> crateApiTextModelsTextModelSize({
    required TextModelEntry entry,
  }) async {
    sizeRequests++;
    throw AnyhowException('offline');
  }

  @override
  Stream<TextModelEvent> crateApiTextModelsTextModelDownload({
    required TextModelEntry entry,
    required String root,
  }) {
    this.root = root;
    requested = entry.file;
    running = StreamController<TextModelEvent>();
    return running!.stream;
  }

  @override
  void crateApiTextModelsTextModelCancel() => cancels++;
}

const TextModelEntry _qwen = TextModelEntry(
  name: 'qwen3_0_6b-cpu',
  file: 'qwen.tar.xz',
  sha256: 'ef',
  url: 'https://example.invalid/qwen.tar.xz',
);
const TextModelEntry _qwenDml = TextModelEntry(
  name: 'qwen3_0_6b-dml',
  file: 'qwen-dml.tar.xz',
  sha256: '01',
  url: 'https://example.invalid/qwen-dml.tar.xz',
);
const TextModelEntry _smolLm = TextModelEntry(
  name: 'smollm2_135m_instruct-cpu',
  file: 'smol.tar.xz',
  sha256: '02',
  url: 'https://example.invalid/smol.tar.xz',
);
const TextModelEntry _smolLmWeb = TextModelEntry(
  name: 'smollm2_135m_instruct-web',
  file: 'smol-web.tar.xz',
  sha256: '03',
  url: 'https://example.invalid/smol-web.tar.xz',
);

class _Client implements TextClient {
  _Client({this.localAvailable = true});

  @override
  final bool localAvailable;

  @override
  BrowserTextModel? get browser => null;

  @override
  Stream<TextEvent> generate(
    PlaygroundSettings settings,
    List<TextMessage> messages,
  ) => const Stream<TextEvent>.empty();

  @override
  void cancel() {}
}

/// What an earlier run saved; answers once the test lets it.
class _Saved implements PlaygroundSettingsStore {
  _Saved(this.settings);

  PlaygroundSettings? settings;
  int saves = 0;
  final Completer<void> read = Completer<void>();

  @override
  Future<PlaygroundSettings?> load() async {
    await read.future;
    return settings;
  }

  @override
  Future<void> save(PlaygroundSettings settings) async {
    saves++;
    this.settings = settings;
  }
}

/// A loop that only notes who was asked.
class _Asked implements AgentBridge {
  final List<TextSource> sources = <TextSource>[];

  @override
  Stream<AgentEventItem> run({
    required TextSource source,
    required List<TextMessage> messages,
    required List<TextTool> tools,
    required AgentRunOptions options,
  }) {
    sources.add(source);
    return const Stream<AgentEventItem>.empty();
  }

  @override
  void approve(String callId) {}

  @override
  void deny(String callId, String? reason) {}

  @override
  void cancel() {}

  @override
  void toolResult(String callId, {required bool ok, required String content}) {}
}

TextModelEvent _done(String dir) => TextModelEvent(
  kind: TextModelEventKind.done,
  bytes: BigInt.from(2000000),
  modelDir: dir,
);

TextModelEvent _progress(int bytes, int? total) => TextModelEvent(
  kind: TextModelEventKind.progress,
  bytes: BigInt.from(bytes),
  total: total == null ? null : BigInt.from(total),
);

TextModelEvent _failed(TextModelFailureKind kind, String message) =>
    TextModelEvent(
      kind: TextModelEventKind.failed,
      bytes: BigInt.zero,
      failure: TextModelFailure(kind: kind, message: message),
    );

void main() {
  final api = _Models();
  setUpAll(() => RustLib.initMock(api: api));
  setUp(() {
    api
      ..catalog = const <TextModelEntry>[_smol]
      ..installed = <String, String>{}
      ..sizeRequests = 0
      ..running = null
      ..cancels = 0;
  });

  Future<(AiPlaygroundController, NativeModelStore)> pumpView(
    WidgetTester tester, {
    PlaygroundSettings? settings = const PlaygroundSettings(
      kind: PlaygroundSourceKind.local,
    ),
    bool localAvailable = true,
    PlaygroundSettingsStore? saved,
    AgentBridge? agent,
    Size size = const Size(1280, 2400),
    Locale locale = const Locale('en'),
    Map<String, int> archiveBytes = _bytes,
  }) async {
    tester.view.physicalSize = size;
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final controller = AiPlaygroundController(
      client: _Client(localAvailable: localAvailable),
      store: saved,
    );
    addTearDown(controller.dispose);
    if (settings != null) controller.updateSettings(settings);
    if (saved != null) unawaited(controller.restore());
    final store = NativeModelStore(
      root: () async => '/support/models/llm',
      archiveBytes: archiveBytes,
    );
    addTearDown(store.dispose);
    AgentModeController? agentMode;
    if (agent != null) {
      agentMode = AgentModeController(
        actHost: NoAgentActs(),
        bridge: agent,
        defaults: () => AgentRunOptions(
          maxSteps: 2,
          maxTokens: 64,
          maxMillis: BigInt.from(1000),
          toolTimeoutMillis: BigInt.from(500),
          generation: const PlaygroundSettings().options(),
        ),
      );
      addTearDown(agentMode.dispose);
      addTearDown(() => aiModeShown.value = AiMode.chat);
    }
    await tester.pumpWidget(
      MaterialApp(
        locale: locale,
        builder: anthologyMaterialBuilder,
        localizationsDelegates: <LocalizationsDelegate<dynamic>>[
          AppLocalizations.delegate,
          ...anthologyLocalizationsDelegates,
          AnthologyLocalizations.delegate,
        ],
        supportedLocales: AppLocalizations.supportedLocales,
        home: Scaffold(
          body: scrolledPage(
            AiPlaygroundView(
              controller: controller,
              models: store,
              agent: agentMode,
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    return (controller, store);
  }

  final sample = find.text('What is the capital of France?');
  final agentSample = find.text('Is the camera running?');
  bool fieldOpen(WidgetTester tester) =>
      tester.widgetList<TextField>(find.byType(TextField)).last.enabled ?? true;

  testWidgets(
    'a fresh install offers the model on this device, and a question only once it is there',
    (tester) async {
      api.catalog = const <TextModelEntry>[_smolLm, _smolLmWeb];
      final (controller, _) = await pumpView(tester, settings: null);
      expect(find.text('SmolLM2-135M: 270 MB'), findsOneWidget);
      expect(
        find.textContaining('540 MB'),
        findsNothing,
        reason: "the web's export is the same model, twice as big",
      );
      expect(find.text('Download a model first'), findsOneWidget);
      expect((sample.evaluate().length, fieldOpen(tester)), (0, false));
      await tester.tap(find.text('Download'));
      await tester.pump();
      api.running!.add(_progress(1000000, 2000000));
      await tester.pump();
      expect(find.text('Downloading and checking: 1 of 2 MB'), findsOneWidget);
      expect(find.text('Download a model first'), findsNothing);
      expect(find.text('The model is still loading'), findsOneWidget);
      expect((sample.evaluate().length, fieldOpen(tester)), (0, false));
      api.running!.add(_done('/m/smollm2_135m_instruct-cpu'));
      await tester.pumpAndSettle();
      expect((sample.evaluate().length, fieldOpen(tester)), (1, true));
      expect(
        (controller.settings.kind, controller.settings.modelDir),
        (PlaygroundSourceKind.local, '/m/smollm2_135m_instruct-cpu'),
      );
    },
  );

  /// The catalog this version carries, as OxidANT reads it from its lock.
  final locked = <TextModelEntry>[
    for (final line in File(
      'third_party/OxidANT/resources/models/llm.lock',
    ).readAsLinesSync())
      if (line.split(RegExp(r'\s+')) case [final sha256, final file, final url]
          when sha256.length == 64)
        TextModelEntry(
          name: file.replaceFirst('.tar.xz', ''),
          file: file,
          sha256: sha256,
          url: url,
        ),
  ];

  test('every download of the lock has its size in the code, and no other', () {
    expect(<String>{
      for (final model in locked) model.sha256,
    }, modelArchiveBytes.keys.toSet());
  });

  for (final (language, mark, best, note, qwen, smol)
      in const <(String, String, String, String, String, String)>[
        (
          'de',
          'Empfohlen',
          'Qwen3.5-2B: 1004 MB',
          'Die besten Antworten, auch auf Deutsch. Langsamer. Braucht 2,2 GB Arbeitsspeicher.',
          'Qwen3-0.6B: 320 MB',
          'SmolLM2-135M: 70 MB',
        ),
        (
          'en',
          'Recommended',
          'Qwen3.5-2B: 1004 MB',
          'The best answers, also in German. Slower. Needs 2.2 GB of memory.',
          'Qwen3-0.6B: 320 MB',
          'SmolLM2-135M: 70 MB',
        ),
        (
          'fr',
          'Recommandé',
          'Qwen3.5-2B : 1004 Mo',
          'Les meilleures réponses, aussi en français. Plus lent. Demande 2,2 Go de mémoire.',
          'Qwen3-0.6B : 320 Mo',
          'SmolLM2-135M : 70 Mo',
        ),
      ]) {
    testWidgets(
      'a first start in $language recommends the best model first, with its size and without a request',
      (tester) async {
        expect(
          locked.first.name,
          startsWith('smollm2'),
          reason: 'the lock keeps its own order',
        );
        api.catalog = locked;
        await pumpView(
          tester,
          settings: null,
          locale: Locale(language),
          archiveBytes: modelArchiveBytes,
        );
        final marked = find.text(mark);
        expect(marked, findsOneWidget);
        final double top = tester.getTopLeft(marked).dy;
        final double first = tester.getTopLeft(find.text(best)).dy;
        expect(first, greaterThan(top));
        final double says = tester.getTopLeft(find.text(note).first).dy;
        expect(says, greaterThan(first));
        final double second = tester.getTopLeft(find.text(qwen)).dy;
        expect(second, greaterThan(says));
        expect(tester.getTopLeft(find.text(smol)).dy, greaterThan(second));
        expect(api.sizeRequests, 0);
        final buttons = find.byIcon(Icons.download);
        await tester.tap(buttons.first);
        await tester.pump();
        expect(
          api.requested,
          locked.singleWhere((model) => model.name == 'qwen3_5_2b-cpu').file,
        );
        expect(api.sizeRequests, 0);
      },
    );
  }

  testWidgets(
    'of two models that are there the one with the better answers is used',
    (tester) async {
      api
        ..catalog = locked
        ..installed = const <String, String>{
          'qwen3_0_6b-cpu.tar.xz': '/m/qwen3_0_6b-cpu',
          'qwen3_5_2b-cpu.tar.xz': '/m/qwen3_5_2b-cpu',
        };
      final (controller, _) = await pumpView(tester, settings: null);
      await tester.pumpAndSettle();
      expect(controller.settings.modelDir, '/m/qwen3_5_2b-cpu');
    },
  );

  testWidgets('a single model is not marked: there is nothing to choose', (
    tester,
  ) async {
    api.catalog = const <TextModelEntry>[_qwen];
    await pumpView(tester);
    expect(find.text('Recommended'), findsNothing);
  });

  testWidgets('a phone shows a failed download without scrolling', (
    tester,
  ) async {
    await tester.runAsync(loadAnthologyFonts);
    api.catalog = const <TextModelEntry>[_smolLm, _qwen, _qwenDml];
    await pumpView(tester, size: const Size(390, 844));
    // The last model, with the list scrolled as far as it goes.
    final last = find.text('Download').last;
    await tester.ensureVisible(last);
    await tester.pump();
    await tester.tap(last);
    await tester.pump();
    api.running!.add(
      _failed(TextModelFailureKind.unreachable, 'no route to host'),
    );
    await tester.pumpAndSettle();
    final Rect said = tester.getRect(find.text('no route to host'));
    expect(said.top, greaterThan(0));
    expect(
      said.bottom,
      lessThan(tester.getRect(find.byType(TextField).first).top),
      reason: 'the notice is behind the message field',
    );
  });

  testWidgets('a phone shows the note of a model whole', (tester) async {
    await tester.runAsync(loadAnthologyFonts);
    api
      ..catalog = const <TextModelEntry>[_smolLm]
      ..installed = <String, String>{_smolLm.file: '/m/smol'};
    await pumpView(tester, size: const Size(390, 2400));
    expect(
      tester
          .getSize(find.text('Small and fast, answers in English only.'))
          .width,
      greaterThan(250),
      reason: 'beside the button there is room for two words',
    );
  });

  for (final Locale locale in AppLocalizations.supportedLocales) {
    testWidgets(
      'a phone in ${locale.languageCode} shows each sample question of its language whole',
      (tester) async {
        await tester.runAsync(loadAnthologyFonts);
        api
          ..catalog = const <TextModelEntry>[_qwen]
          ..installed = <String, String>{_qwen.file: '/m/qwen3_0_6b-cpu'};
        await pumpView(
          tester,
          size: const Size(390, 2400),
          locale: locale,
          agent: _Asked(),
        );
        final AppLocalizations l10n = lookupAppLocalizations(locale);
        for (final (mode, questions) in <(String, List<String>)>[
          (l10n.aiModeChat, chatExamplePrompts(l10n)),
          (l10n.aiModeAgent, agentExamplePrompts(l10n)),
        ]) {
          await tester.tap(find.text(mode));
          // Every width of a phone: a chip cut a question off at some of them only.
          for (double width = 320; width <= 430; width += 5) {
            tester.view.physicalSize = Size(width, 2400);
            await tester.pumpAndSettle();
            for (final String question in questions) {
              final paragraph = tester.renderObject<RenderParagraph>(
                find.descendant(
                  of: find.text(question),
                  matching: find.byType(RichText),
                ),
              );
              expect(
                paragraph.size.height,
                greaterThanOrEqualTo(
                  paragraph.getMinIntrinsicHeight(paragraph.size.width),
                ),
                reason: '"$question" is cut off at $width',
              );
              expect(paragraph.didExceedMaxLines, isFalse);
              expect(paragraph.overflow == TextOverflow.fade, isFalse);
            }
          }
        }
      },
    );
  }

  test('no sample question stays in English on a German or French page', () {
    List<String> questions(String language) {
      final l10n = lookupAppLocalizations(Locale(language));
      return <String>[
        ...chatExamplePrompts(l10n),
        ...agentExamplePrompts(l10n),
      ];
    }

    final english = questions('en');
    for (final String language in const <String>['de', 'fr']) {
      final own = questions(language);
      expect(own, hasLength(english.length));
      expect(own.toSet().intersection(english.toSet()), isEmpty);
    }
  });

  testWidgets('where no model runs, the empty chat asks for a server', (
    tester,
  ) async {
    final (controller, _) = await pumpView(
      tester,
      settings: null,
      localAvailable: false,
    );
    expect(
      find.text('Enter the address of the server that should answer you.'),
      findsOneWidget,
    );
    expect(find.text('Enter a server first'), findsOneWidget);
    expect((sample.evaluate().length, fieldOpen(tester)), (0, false));
    final address = find.byKey(const ValueKey<String>('serverAddress'));
    await tester.enterText(address, 'my server');
    await tester.enterText(
      find.byKey(const ValueKey<String>('serverModel')),
      'qwen3:4b',
    );
    await tester.pump();
    await tester.tap(find.text('Use this server'));
    await tester.pump();
    expect(
      find.textContaining("This is not a server's address."),
      findsOneWidget,
    );
    expect((sample.evaluate().length, fieldOpen(tester)), (0, false));
    await tester.enterText(address, 'nas:8080/v1');
    await tester.tap(find.text('Use this server'));
    await tester.pumpAndSettle();
    expect(
      find.text('Answers come from the server http://nas:8080 (qwen3:4b).'),
      findsOneWidget,
    );
    expect((sample.evaluate().length, fieldOpen(tester)), (1, true));
    expect(controller.settings.source().baseUrl, 'http://nas:8080');
  });

  for (final (name, before) in <(String, PlaygroundSettings)>[
    (
      'server',
      const PlaygroundSettings(baseUrl: 'http://e', model: 'm', seed: 3),
    ),
    (
      'model',
      const PlaygroundSettings(
        kind: PlaygroundSourceKind.local,
        modelDir: '/m/tiny',
        provider: 'cuda',
      ),
    ),
  ]) {
    testWidgets(
      'a saved $name stays the choice, though another model is on this device',
      (tester) async {
        api
          ..catalog = const <TextModelEntry>[_smol, _tiny]
          ..installed = <String, String>{
            _smol.file: '/m/smollm2',
            _tiny.file: '/m/tiny',
          };
        final saved = _Saved(before);
        final (controller, _) = await pumpView(
          tester,
          settings: null,
          saved: saved,
        );
        expect(sample, findsNothing, reason: 'the choice is not read yet');
        saved.read.complete();
        await tester.pumpAndSettle();
        expect(controller.settings.toJson(), before.toJson());
        expect(saved.saves, 0);
        expect((sample.evaluate().length, fieldOpen(tester)), (1, true));
      },
    );
  }

  testWidgets(
    "a model for the graphics card runs there, and the processor's one does not",
    (tester) async {
      api
        ..catalog = const <TextModelEntry>[_qwen, _qwenDml]
        ..installed = <String, String>{
          _qwen.file: '/m/qwen3_0_6b-cpu',
          _qwenDml.file: '/m/qwen3_0_6b-dml',
        };
      final (controller, _) = await pumpView(
        tester,
        settings: const PlaygroundSettings(
          kind: PlaygroundSourceKind.local,
          modelDir: '/m/qwen3_0_6b-cpu',
        ),
      );
      (String?, String) chosen() {
        final source = controller.settings.source();
        return (source.modelDir, source.provider);
      }

      expect(chosen(), ('/m/qwen3_0_6b-cpu', 'cpu'));
      await tester.tap(find.text('Use'));
      await tester.pumpAndSettle();
      expect(chosen(), ('/m/qwen3_0_6b-dml', 'dml'));
      await tester.tap(find.text('Use'));
      await tester.pumpAndSettle();
      expect(chosen(), ('/m/qwen3_0_6b-cpu', 'cpu'));
    },
  );

  testWidgets(
    'a graphics card model saved without its device gets it when the page opens',
    (tester) async {
      api
        ..catalog = const <TextModelEntry>[_qwenDml]
        ..installed = <String, String>{_qwenDml.file: '/m/qwen3_0_6b-dml'};
      final (controller, _) = await pumpView(
        tester,
        settings: const PlaygroundSettings(
          kind: PlaygroundSourceKind.local,
          modelDir: '/m/qwen3_0_6b-dml',
        ),
      );
      expect(controller.settings.provider, 'dml');
    },
  );

  testWidgets(
    'the chosen server answers the agent too, though Qwen3 is on this device',
    (tester) async {
      api
        ..catalog = const <TextModelEntry>[_qwen]
        ..installed = <String, String>{_qwen.file: '/m/qwen3_0_6b-cpu'};
      final asked = _Asked();
      await pumpView(
        tester,
        settings: const PlaygroundSettings(baseUrl: 'http://e', model: 'm'),
        agent: asked,
      );
      await tester.tap(find.text('Agent'));
      await tester.pumpAndSettle();
      await tester.tap(agentSample);
      await tester.pumpAndSettle();
      expect(
        (asked.sources.single.baseUrl, asked.sources.single.modelDir),
        ('http://e', null),
      );
    },
  );

  testWidgets(
    'an agent whose model has no tools says so, and offers the one that has',
    (tester) async {
      api
        ..catalog = const <TextModelEntry>[_smolLm, _qwen]
        ..installed = <String, String>{
          _smolLm.file: '/m/smollm2_135m_instruct-cpu',
        };
      final asked = _Asked();
      final (controller, _) = await pumpView(
        tester,
        settings: const PlaygroundSettings(
          kind: PlaygroundSourceKind.local,
          modelDir: '/m/smollm2_135m_instruct-cpu',
        ),
        agent: asked,
      );
      expect(sample, findsOneWidget, reason: 'the chat needs no tools');
      await tester.tap(find.text('Agent'));
      await tester.pumpAndSettle();
      expect(
        find.text(
          'The agent needs a model that can look things up and change things, and SmolLM2-135M cannot.',
        ),
        findsOneWidget,
      );
      expect(find.text('Choose another model first'), findsOneWidget);
      expect((agentSample.evaluate().length, fieldOpen(tester)), (0, false));
      expect(find.textContaining('Qwen3-0.6B: '), findsOneWidget);
      expect(find.textContaining('SmolLM2-135M: '), findsNothing);
      await tester.tap(find.text('Download'));
      await tester.pump();
      api.running!.add(_done('/m/qwen3_0_6b-cpu'));
      await tester.pumpAndSettle();
      expect(controller.settings.modelDir, '/m/qwen3_0_6b-cpu');
      await tester.tap(agentSample);
      await tester.pumpAndSettle();
      expect(asked.sources.single.modelDir, '/m/qwen3_0_6b-cpu');
      expect(
        find.text('Answered by Qwen3-0.6B on this device'),
        findsOneWidget,
      );
    },
  );

  testWidgets(
    'an agent whose server has a model without tools asks for another model, not for an address',
    (tester) async {
      final asked = _Asked();
      final (controller, _) = await pumpView(
        tester,
        settings: const PlaygroundSettings(
          baseUrl: 'http://e',
          model: 'smollm2_135m_instruct',
        ),
        localAvailable: false,
        agent: asked,
      );
      expect(sample, findsOneWidget, reason: 'the chat needs no tools');
      await tester.tap(find.text('Agent'));
      await tester.pumpAndSettle();
      expect(find.textContaining('and SmolLM2-135M cannot.'), findsOneWidget);
      expect(
        find.text('Enter another model that this server runs.'),
        findsOneWidget,
      );
      expect(find.text('Choose another model first'), findsOneWidget);
      expect(find.textContaining('Enter the address'), findsNothing);
      await tester.enterText(
        find.byKey(const ValueKey<String>('serverModel')),
        'qwen3:4b',
      );
      await tester.pump();
      await tester.tap(find.text('Use this server'));
      await tester.pumpAndSettle();
      await tester.tap(agentSample);
      await tester.pumpAndSettle();
      expect(controller.settings.baseUrl, 'http://e');
      expect(asked.sources.single.model, 'qwen3:4b');
    },
  );

  testWidgets(
    'who answers stands above the conversation once, on a narrow phone too',
    (tester) async {
      await tester.runAsync(loadAnthologyFonts);
      api
        ..catalog = const <TextModelEntry>[_qwen]
        ..installed = <String, String>{_qwen.file: '/m/qwen3_0_6b-cpu'};
      await pumpView(tester, size: const Size(320, 2400), agent: _Asked());
      for (final String mode in <String>['Chat', 'Agent']) {
        await tester.tap(find.text(mode));
        await tester.pumpAndSettle();
        final words = find.textContaining('Qwen3-0.6B on this device');
        expect(words, findsOneWidget, reason: mode);
        expect(find.textContaining('genai'), findsNothing, reason: mode);
        expect(
          tester
              .renderObject<RenderParagraph>(
                find.descendant(of: words, matching: find.byType(RichText)),
              )
              .didExceedMaxLines,
          isFalse,
        );
      }
    },
  );

  testWidgets(
    'choosing this device in the settings takes the model that is there',
    (tester) async {
      api
        ..catalog = const <TextModelEntry>[_smolLm, _qwen]
        ..installed = <String, String>{_qwen.file: '/m/qwen3_0_6b-cpu'};
      // The agent shows the models of this device beside a server whose model has no tools.
      final (controller, _) = await pumpView(
        tester,
        settings: const PlaygroundSettings(
          baseUrl: 'http://e',
          model: 'smollm2_135m_instruct-cpu',
        ),
        agent: _Asked(),
      );
      await tester.tap(find.text('Agent'));
      await tester.pumpAndSettle();
      expect(controller.settings.modelDir, isEmpty);
      await tester.tap(find.text('Model and settings'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('This device'));
      // The provider picker keeps looking, so the page never settles.
      await tester.pump();
      await tester.pump();
      expect(controller.settings.modelDir, '/m/qwen3_0_6b-cpu');
      expect(agentSample, findsOneWidget);
    },
  );

  testWidgets(
    'a list of models that cannot be read says so, and is read again',
    (tester) async {
      final store = NativeModelStore(
        root: () async =>
            api.catalog.isEmpty ? throw StateError('no place') : '/m',
        archiveBytes: _bytes,
      );
      addTearDown(store.dispose);
      Future<void> show() => tester.pumpWidget(
        MaterialApp(
          builder: anthologyMaterialBuilder,
          localizationsDelegates: const <LocalizationsDelegate<dynamic>>[
            AppLocalizations.delegate,
            ...anthologyLocalizationsDelegates,
          ],
          home: Scaffold(
            body: NativeModelPanel(
              store: store,
              selected: '',
              onUse: (_, _) {},
            ),
          ),
        ),
      );
      api.catalog = const <TextModelEntry>[];
      await show();
      await tester.pumpAndSettle();
      expect(find.textContaining('no place'), findsOneWidget);
      api.catalog = const <TextModelEntry>[_smol];
      await tester.pumpWidget(const SizedBox());
      await show();
      await tester.pumpAndSettle();
      expect(find.text('smollm2: 270 MB'), findsOneWidget);
      expect(find.textContaining('no place'), findsNothing);
    },
  );

  testWidgets('a download that ends away from the page is used all the same', (
    tester,
  ) async {
    final (controller, _) = await pumpView(tester);
    await tester.tap(find.text('Download'));
    await tester.pump();
    await tester.pumpWidget(const SizedBox());
    api.running!.add(_done('/m/smollm2'));
    await tester.pumpAndSettle();
    expect(controller.settings.modelDir, '/m/smollm2');
  });

  testWidgets(
    'the catalog shows the size, a download streams progress, and the model is used',
    (tester) async {
      final (controller, _) = await pumpView(tester);
      expect(find.text('smollm2: 270 MB'), findsOneWidget);
      expect(find.text('Download a model first'), findsOneWidget);
      await tester.tap(find.text('Download'));
      await tester.pump();
      expect(api.root, '/support/models/llm');
      api.running!.add(_progress(1000000, 2000000));
      await tester.pump();
      expect(find.text('Downloading and checking: 1 of 2 MB'), findsOneWidget);
      expect(
        tester
            .widget<LinearProgressIndicator>(
              find.byType(LinearProgressIndicator),
            )
            .value,
        0.5,
      );
      api.running!.add(
        TextModelEvent(
          kind: TextModelEventKind.done,
          bytes: BigInt.from(2000000),
          modelDir: '/support/models/llm/smollm2',
        ),
      );
      await tester.pumpAndSettle();
      expect(controller.settings.modelDir, '/support/models/llm/smollm2');
      expect(find.text('In use'), findsOneWidget);
      expect(find.text('Download a model first'), findsNothing);
    },
  );

  testWidgets('a failed SHA-256 check is shown and nothing is used', (
    tester,
  ) async {
    final (controller, store) = await pumpView(tester);
    await tester.tap(find.text('Download'));
    await tester.pump();
    api.running!.add(_progress(0, null));
    await tester.pump();
    expect(find.text('Downloading and checking: 0 of 270 MB'), findsOneWidget);
    api.running!.add(
      _failed(TextModelFailureKind.hashMismatch, 'sha256 00, the lock says ab'),
    );
    await tester.pumpAndSettle();
    expect(
      find.text('The download arrived damaged and was deleted. Try again.'),
      findsOneWidget,
    );
    expect(find.text('sha256 00, the lock says ab'), findsOneWidget);
    expect(controller.settings.modelDir, isEmpty);
    expect(store.installed, isEmpty);
    expect(find.text('Download'), findsOneWidget);
  });

  testWidgets(
    'the panel says that it unpacks, for which the core has no figures',
    (tester) async {
      await pumpView(tester);
      await tester.tap(find.text('Download'));
      await tester.pump();
      api.running!.add(_progress(1999999, 2000000));
      await tester.pump(const Duration(milliseconds: 1));
      expect(find.text('Unpacking the model'), findsNothing);
      api.running!.add(_progress(2000000, 2000000));
      await tester.pump(const Duration(milliseconds: 1));
      expect(find.text('Unpacking the model'), findsOneWidget);
      expect(find.textContaining('Downloading'), findsNothing);
      expect(
        tester
            .widget<LinearProgressIndicator>(
              find.byType(LinearProgressIndicator),
            )
            .value,
        isNull,
        reason: 'a full bar looks as if nothing happened any more',
      );
    },
  );

  testWidgets(
    'an unpacked model is used on load, and a running download can be cancelled',
    (tester) async {
      api
        ..catalog = const <TextModelEntry>[_smol, _tiny]
        ..installed = <String, String>{'smollm2.tar.xz': '/m/smollm2'};
      final (controller, _) = await pumpView(tester);
      expect(controller.settings.modelDir, '/m/smollm2');
      expect(find.text('tiny: size not known yet'), findsOneWidget);
      await tester.tap(find.text('Download'));
      await tester.pump();
      await tester.tap(find.text('Cancel download'));
      expect(api.cancels, 1);
      await tester.pump();
      expect(find.text('Ending the download'), findsOneWidget);
      api.running!.add(_failed(TextModelFailureKind.cancelled, 'cancelled'));
      await tester.pumpAndSettle();
      expect(
        find.text('The download was cancelled; nothing was kept.'),
        findsOneWidget,
      );
      expect(controller.settings.modelDir, '/m/smollm2');
    },
  );

  testWidgets('a second unpacked model can be picked', (tester) async {
    api
      ..catalog = const <TextModelEntry>[_smol, _tiny]
      ..installed = <String, String>{
        'smollm2.tar.xz': '/m/smollm2',
        'tiny.tar.xz': '/m/tiny',
      };
    final (controller, _) = await pumpView(tester);
    await tester.tap(find.text('Use'));
    await tester.pumpAndSettle();
    expect(controller.settings.modelDir, '/m/tiny');
  });

  test('a stream error without a kind is kept as text', () async {
    final store = NativeModelStore(root: () async => '/r');
    addTearDown(store.dispose);
    await store.load();
    final result = store.download(_smol);
    expect(store.downloading, 'smollm2.tar.xz');
    // A second download waits for the first.
    expect(await store.download(_smol), isNull);
    api.running!.addError(AnyhowException('panic'));
    expect(await result, isNull);
    expect((store.error, store.downloading), ('panic', null));
    final again = store.download(_smol);
    await api.running!.close();
    expect(await again, isNull);
  });

  testWidgets('a download that waits for another one says so', (tester) async {
    final other = NativeModelStore(root: () async => '/other');
    await other.load();
    final first = other.download(_smol);
    final (_, store) = await pumpView(tester);
    final second = store.download(_smol);
    await tester.pump();
    const words =
        'The app finishes the download of the other model first, then this one.';
    expect(find.text(words), findsOneWidget);
    api.running!.add(_done('/other/smollm2'));
    await first;
    await tester.pump();
    expect(find.text(words), findsNothing);
    api.running!.add(_done('/m/smollm2'));
    expect(await second, '/m/smollm2');
    await tester.pumpAndSettle();
    other.dispose();
  });

  test('every failure kind has its sentence', () {
    final l10n = AppLocalizationsEn();
    String said(TextModelFailureKind kind) => describeModelFailure(kind, l10n);
    for (final kind in <TextModelFailureKind>[
      TextModelFailureKind.unreachable,
      TextModelFailureKind.httpStatus,
      TextModelFailureKind.truncated,
    ]) {
      expect(
        said(kind),
        'The download did not work. Check the internet connection and try again.',
      );
    }
    expect(
      said(TextModelFailureKind.archive),
      'The downloaded model could not be unpacked. Perhaps too little space is free. Make room and try again.',
    );
    expect(
      said(TextModelFailureKind.storage),
      'The model could not be saved. Perhaps too little space is free. Make room and try again.',
    );
    for (final kind in <TextModelFailureKind>[
      TextModelFailureKind.unsupported,
      TextModelFailureKind.lock,
    ]) {
      expect(said(kind), 'This version of the app cannot download models.');
    }
    for (final kind in TextModelFailureKind.values) {
      expect(said(kind), isNotEmpty);
    }
  });
}
