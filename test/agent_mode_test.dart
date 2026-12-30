// The agent mode against a fake bridge: event mapping, the act gate, the acts' checks and which model answers.
@TestOn('vm')
library;

import 'dart:async';
import 'dart:convert';

import 'package:anthology/Widgets/Chat/agent_event.dart';
import 'package:anthology/Widgets/Status/status_widgets.dart';
import 'package:anthology/Widgets/page_stage.dart';
import 'package:anthology/l10n/anthology_localizations.dart';
import 'package:anthology/material_compatibility.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:omni_accelerant/Pages/AiPlaygroundPage/agent/agent_acts.dart';
import 'package:omni_accelerant/Pages/AiPlaygroundPage/agent/agent_panel.dart';
import 'package:omni_accelerant/Pages/AiPlaygroundPage/agent/agent_session.dart';
import 'package:omni_accelerant/Pages/AiPlaygroundPage/ai_page_frame.dart';
import 'package:omni_accelerant/Pages/AiPlaygroundPage/ai_playground_controller.dart';
import 'package:omni_accelerant/Pages/AiPlaygroundPage/ai_playground_page.dart';
import 'package:omni_accelerant/Pages/AiPlaygroundPage/answer_source.dart';
import 'package:omni_accelerant/Pages/AiPlaygroundPage/browser_text_model.dart';
import 'package:omni_accelerant/Pages/AiPlaygroundPage/playground_settings.dart';
import 'package:omni_accelerant/Pages/AiPlaygroundPage/text_client.dart';
import 'package:omni_accelerant/Pages/StreamPage/observant_api.dart';
import 'package:omni_accelerant/l10n/app_localizations.dart';
import 'package:omni_accelerant/src/rust/api/agent.dart';
import 'package:omni_accelerant/src/rust/api/text.dart';

import 'support/scrolled_page.dart';

/// Records every call in order; a test feeds the loop's events.
class _FakeBridge implements AgentBridge {
  final List<String> log = <String>[];
  StreamController<AgentEventItem> events = StreamController<AgentEventItem>();
  List<TextTool> tools = const <TextTool>[];
  TextSource? source;

  @override
  Stream<AgentEventItem> run({
    required TextSource source,
    required List<TextMessage> messages,
    required List<TextTool> tools,
    required AgentRunOptions options,
  }) {
    this.source = source;
    this.tools = tools;
    log.add('run');
    return events.stream;
  }

  @override
  void approve(String callId) => log.add('approve $callId');

  @override
  void deny(String callId, String? reason) => log.add('deny $callId');

  @override
  void cancel() => log.add('cancel');

  @override
  void toolResult(String callId, {required bool ok, required String content}) =>
      log.add('result $callId $ok $content');
}

class _FakeHost implements AgentActHost {
  _FakeHost({
    this.webcamAvailable = true,
    this.esp32Available = false,
    this.observantAvailable = false,
  });

  @override
  final bool webcamAvailable;
  @override
  final bool esp32Available;
  @override
  final bool observantAvailable;
  final List<String> did = <String>[];

  /// Holds the next settings POST back until the test lets it go.
  Completer<void>? observantWait;

  /// What ObservANT answers the next settings POST; null is no answer.
  ObservantReply? observantReply = (status: 200, body: '{"rotate":90}');

  @override
  int get classCount => 80;

  @override
  TextTool get clearDetectionHistoryTool => const TextTool(
    name: 'clear_detection_history',
    description: 'Forgets the history.',
    parameters:
        '{"type":"object","properties":{},"additionalProperties":false}',
    acts: true,
  );

  @override
  bool cameraRunning = false;

  @override
  bool streamPageOpen = true;

  @override
  void startCamera() => did.add('start');

  @override
  void stopCamera() => did.add('stop');

  @override
  void setClasses(List<int> ids) => did.add('classes $ids');

  @override
  void setThreshold(double threshold) => did.add('threshold $threshold');

  @override
  void clearDetectionHistory() => did.add('clear');

  @override
  void setLed(int red, int green, int blue, int blinkMs) =>
      did.add('led $red $green $blue $blinkMs');

  @override
  Future<ObservantReply?> saveObservantSettings(
    Map<String, Object> update,
  ) async {
    did.add('observant ${jsonEncode(update)}');
    await observantWait?.future;
    return observantReply;
  }
}

/// A chat backend that is never asked: the agent tab does not use it.
class _NoChat implements TextClient {
  @override
  bool get localAvailable => false;

  @override
  BrowserTextModel? get browser => null;

  @override
  Stream<TextEvent> generate(PlaygroundSettings s, List<TextMessage> m) =>
      throw StateError('the chat was asked');

  @override
  void cancel() {}
}

/// A chat that names a server, so the agent can ask it too.
AiPlaygroundController _served() {
  final playground = AiPlaygroundController(client: _NoChat())
    ..updateSettings(const PlaygroundSettings(baseUrl: 'http://e', model: 'm'));
  addTearDown(playground.dispose);
  return playground;
}

Widget _app(Widget child, {Locale? locale}) => MaterialApp(
  locale: locale,
  builder: anthologyMaterialBuilder,
  localizationsDelegates: <LocalizationsDelegate<dynamic>>[
    AppLocalizations.delegate,
    ...anthologyLocalizationsDelegates,
    AnthologyLocalizations.delegate,
  ],
  supportedLocales: AppLocalizations.supportedLocales,
  home: Scaffold(body: scrolledPage(child)),
);

AgentEventItem _item(
  AgentEventKind kind, {
  String? callId,
  String? name,
  String? arguments,
  bool needsApproval = false,
  String? text,
  String? finish,
}) => AgentEventItem(
  kind: kind,
  callId: callId,
  name: name,
  argumentsJson: arguments,
  needsApproval: needsApproval,
  text: text,
  finish: finish,
);

final AgentRunOptions _options = AgentRunOptions(
  maxSteps: 8,
  maxTokens: 2048,
  maxMillis: BigInt.from(30000),
  toolTimeoutMillis: BigInt.from(5000),
  generation: const TextOptions(
    maxNewTokens: 8,
    temperature: 0,
    topP: 1,
    topK: 50,
    stop: <String>[],
    tools: <TextTool>[],
    toolChoice: TextToolChoice.auto,
  ),
);

BridgeAgentSession _session(_FakeBridge bridge, _FakeHost host) =>
    BridgeAgentSession(
      acts: agentActs(host),
      source: const TextSource(provider: 'cpu', baseUrl: 'http://x'),
      messages: const <TextMessage>[
        TextMessage(role: 'user', content: 'hi', toolCalls: <TextToolCall>[]),
      ],
      options: _options,
      bridge: bridge,
    );

void main() {
  test('every flat event maps to its kind; a missing field is refused', () {
    final step = agentEventOf(
      AgentEventItem(
        kind: AgentEventKind.step,
        needsApproval: false,
        stepIndex: 1,
        stepsLeft: 6,
        tokensLeft: 900,
        millisLeft: BigInt.from(4000),
      ),
    );
    expect(step, isA<AgentStep>());
    expect(((step as AgentStep).index, step.budgetLeft.millis), (1, 4000));
    final call = agentEventOf(
      _item(
        AgentEventKind.toolCall,
        callId: 'c',
        name: 'stop_camera',
        arguments: '{}',
        needsApproval: true,
      ),
    );
    expect((call as AgentToolCall).needsApproval, isTrue);
    expect(
      agentEventOf(_item(AgentEventKind.done, finish: 'budget')),
      isA<AgentDone>().having((d) => d.finish, 'finish', AgentFinish.budget),
    );
    expect(
      () => agentEventOf(_item(AgentEventKind.piece)),
      throwsFormatException,
    );
    expect(
      () => agentEventOf(_item(AgentEventKind.done, finish: 'later')),
      throwsFormatException,
    );
  });

  test('the acts keep their names on every target; a target that cannot run one hides it', () {
    final desktop = agentActs(
      _FakeHost(esp32Available: true, observantAvailable: true),
    );
    final none = agentActs(_FakeHost(webcamAvailable: false));
    expect(desktop.map((a) => a.name), none.map((a) => a.name));
    expect(desktop.map((a) => a.name), <String>[
      'start_camera',
      'stop_camera',
      'set_detection_classes',
      'set_detection_threshold',
      'clear_detection_history',
      'set_esp32_led',
      'set_observant_settings',
    ]);
    expect(none.where((a) => a.available), isEmpty);
    final bridge = _FakeBridge();
    _session(bridge, _FakeHost());
    expect(
      bridge.tools.map((t) => t.name),
      isNot(
        anyOf(contains('set_esp32_led'), contains('set_observant_settings')),
      ),
    );
    expect(
      bridge.tools,
      everyElement(isA<TextTool>().having((t) => t.acts, 'acts', true)),
    );
    for (final tool in bridge.tools) {
      expect(jsonDecode(tool.parameters), isA<Map<String, Object?>>());
    }
  });

  test('an act runs only after approve, before its result goes back', () async {
    final bridge = _FakeBridge();
    final host = _FakeHost();
    final session = _session(bridge, host);
    final seen = <AgentEvent>[];
    session.events.listen(seen.add);
    bridge.events
      ..add(
        _item(
          AgentEventKind.toolCall,
          callId: 'a1',
          name: 'set_detection_threshold',
          arguments: '{"threshold":0.4}',
          needsApproval: true,
        ),
      )
      ..add(_item(AgentEventKind.approvalNeeded, callId: 'a1'));
    await pumpEventQueue();
    expect(host.did, isEmpty, reason: 'nothing runs while the user decides');
    await session.approve('a1');
    expect(host.did, <String>['threshold 0.4']);
    expect(bridge.log, <String>[
      'run',
      'approve a1',
      'result a1 true {"threshold":0.4}',
    ]);
    expect(session.ran, <String>['set_detection_threshold']);
    expect(seen.whereType<AgentApprovalNeeded>().single.callId, 'a1');
  });

  test('an act runs once: not on a second Approve, not after a Deny, not after the end', () async {
    final bridge = _FakeBridge();
    final host = _FakeHost();
    final session = _session(bridge, host);
    void call(String id) => bridge.events
      ..add(
        _item(
          AgentEventKind.toolCall,
          callId: id,
          name: 'stop_camera',
          arguments: '{}',
          needsApproval: true,
        ),
      )
      ..add(_item(AgentEventKind.approvalNeeded, callId: id));
    call('twice');
    call('denied');
    call('late');
    await pumpEventQueue();
    await Future.wait(<Future<void>>[
      session.approve('twice'),
      session.approve('twice'),
      session.deny('twice'),
      session.deny('denied'),
      session.approve('denied'),
    ]);
    await bridge.events.close();
    await session.finished;
    await session.approve('late');
    expect(host.did, <String>['stop']);
    expect(bridge.log, <String>[
      'run',
      'approve twice',
      'deny denied',
      'result twice true {"stopped":false}',
    ]);
    expect(
      session.transcript.running,
      isFalse,
      reason: 'a loop that ends without a word is over',
    );
  });

  for (final (String how, void Function(_FakeBridge, BridgeAgentSession) giveUp)
      in <(String, void Function(_FakeBridge, BridgeAgentSession))>[
        (
          'a loop that waited too long',
          (bridge, _) => bridge.events.add(
            const AgentEventItem(
              kind: AgentEventKind.toolResult,
              callId: 'call_1',
              needsApproval: false,
              ok: false,
              error: 'gave no result in 5000 ms',
            ),
          ),
        ),
        ('Stop', (_, session) => session.stop()),
        ('a new question', (_, session) => session.close()),
        ('the end of the run', (bridge, _) => bridge.events.close()),
      ]) {
    test(
      'the result of an act that ends after $how is not kept for the next call of the same id',
      () async {
        final bridge = _FakeBridge();
        final host = _FakeHost(webcamAvailable: false, observantAvailable: true)
          ..observantWait = Completer<void>();
        final session = _session(bridge, host);
        bridge.events
          ..add(
            _item(
              AgentEventKind.toolCall,
              callId: 'call_1',
              name: 'set_observant_settings',
              arguments: '{"rotate":90}',
              needsApproval: true,
            ),
          )
          ..add(_item(AgentEventKind.approvalNeeded, callId: 'call_1'));
        await pumpEventQueue();
        final act = session.approve('call_1');
        await pumpEventQueue();
        giveUp(bridge, session);
        await pumpEventQueue();
        host.observantWait!.complete();
        await act;
        expect(host.did, <String>['observant {"rotate":90}']);
        expect(bridge.log.where((l) => l.startsWith('result')), isEmpty);
      },
    );
  }

  test('each act, once approved, does what its name says', () async {
    final bridge = _FakeBridge();
    final host = _FakeHost(esp32Available: true, observantAvailable: true);
    final session = _session(bridge, host);
    session.events.listen((_) {});
    const calls = <String, String>{
      'start_camera': '{}',
      'stop_camera': '{}',
      'set_detection_classes': '{"class_ids":[15,16]}',
      'set_detection_threshold': '{"threshold":0.5}',
      'clear_detection_history': '{}',
      'set_esp32_led': '{"red":255,"green":0,"blue":0}',
      'set_observant_settings': '{"rotate":90}',
    };
    for (final MapEntry(key: name, value: arguments) in calls.entries) {
      bridge.events.add(
        _item(
          AgentEventKind.toolCall,
          callId: name,
          name: name,
          arguments: arguments,
          needsApproval: true,
        ),
      );
    }
    await pumpEventQueue();
    expect(session.offered, calls.keys);
    for (final name in calls.keys) {
      await session.approve(name);
    }
    expect(host.did, <String>[
      'start',
      'stop',
      'classes [15, 16]',
      'threshold 0.5',
      'clear',
      'led 255 0 0 0',
      'observant {"rotate":90}',
    ]);
    expect(session.ran, calls.keys);
  });

  test("the ObservANT settings act sends only what it names and passes on ObservANT's refusal", () async {
    final bridge = _FakeBridge();
    final host = _FakeHost(webcamAvailable: false, observantAvailable: true);
    final session = _session(bridge, host);
    session.events.listen((_) {});
    const calls = <String, String>{
      'ok': '{"score":0.5,"name":"Futtertrog"}',
      'refused': '{"rotate":45}',
      'unknown': '{"ignore":[]}',
      'empty': '{}',
      'silent': '{"name":"x"}',
    };
    for (final MapEntry(key: id, value: arguments) in calls.entries) {
      bridge.events.add(
        _item(
          AgentEventKind.toolCall,
          callId: id,
          name: 'set_observant_settings',
          arguments: arguments,
          needsApproval: true,
        ),
      );
    }
    await pumpEventQueue();
    expect(session.offered, <String>['set_observant_settings']);
    host.observantReply = (status: 200, body: '{"score":0.5}');
    await session.approve('ok');
    host.observantReply = (
      status: 400,
      body: 'rotate must be 0, 90, 180 or 270 (got 45)',
    );
    await session.approve('refused');
    await session.approve('unknown');
    await session.approve('empty');
    host.observantReply = null;
    await session.approve('silent');
    expect(host.did, <String>[
      'observant {"score":0.5,"name":"Futtertrog"}',
      'observant {"rotate":45}',
      'observant {"name":"x"}',
    ]);
    expect(bridge.log.where((l) => l.startsWith('result')), <String>[
      'result ok true {"settings":{"score":0.5}}',
      'result refused false ObservANT refused it: rotate must be 0, 90, 180 or 270 (got 45)',
      'result unknown false no setting ignore',
      'result empty false name at least one of rotate, score, name or classes',
      'result silent false ObservANT did not answer',
    ]);
  });

  test('a denied act never runs; bad arguments come back as the error the model reads', () async {
    final bridge = _FakeBridge();
    final host = _FakeHost();
    final session = _session(bridge, host);
    session.events.listen((_) {});
    bridge.events
      ..add(
        _item(
          AgentEventKind.toolCall,
          callId: 'd',
          name: 'clear_detection_history',
          arguments: '{}',
          needsApproval: true,
        ),
      )
      ..add(
        _item(
          AgentEventKind.toolCall,
          callId: 'b',
          name: 'set_detection_classes',
          arguments: '{"class_ids":[80]}',
          needsApproval: true,
        ),
      );
    await pumpEventQueue();
    await session.deny('d');
    await session.approve('b');
    await session.stop();
    expect(host.did, isEmpty);
    expect(bridge.log, <String>[
      'run',
      'deny d',
      'approve b',
      'result b false 80 is no class id from 0 to 79',
      'cancel',
    ]);
  });

  test('start_camera without the live camera page answers a tool error and starts nothing', () async {
    final bridge = _FakeBridge();
    final host = _FakeHost()..streamPageOpen = false;
    final session = _session(bridge, host);
    session.events.listen((_) {});
    bridge.events.add(
      _item(
        AgentEventKind.toolCall,
        callId: 's',
        name: 'start_camera',
        arguments: '{}',
        needsApproval: true,
      ),
    );
    await pumpEventQueue();
    await session.approve('s');
    expect(host.did, isEmpty);
    expect(bridge.log, <String>[
      'run',
      'approve s',
      'result s false Camera: Live must be open to start the camera',
    ]);
  });

  test('the chosen source answers, and what it lacks is named', () {
    const server = PlaygroundSettings(baseUrl: 'http://e', model: 'qwen');
    const here = PlaygroundSettings(kind: PlaygroundSourceKind.local);
    AnswerGap? gap(
      PlaygroundSettings settings, {
      bool agent = false,
      bool local = true,
      BrowserTextModel? browser,
    }) => answerGap(
      settings,
      localAvailable: () => local,
      forAgent: agent,
      browser: browser,
    );
    for (final agent in <bool>[false, true]) {
      expect(gap(server, agent: agent, local: false), isNull);
      expect(gap(server.copyWith(baseUrl: '')), AnswerGap.server);
      expect(
        gap(server.copyWith(model: ''), agent: agent),
        AnswerGap.server,
        reason: "OxidANT's client refuses a request without a model",
      );
      expect(gap(here, agent: agent), AnswerGap.model);
      expect(gap(here, agent: agent, local: false), AnswerGap.server);
      expect(
        gap(here.copyWith(modelDir: '/m/qwen3_0_6b-cpu'), agent: agent),
        isNull,
      );
    }
    final smol = here.copyWith(modelDir: r'C:\m\smollm2_135m_instruct-cpu\');
    expect((gap(smol), gap(smol, agent: true)), (null, AnswerGap.tools));
    expect(
      gap(server.copyWith(model: 'smollm2_135m_instruct-cpu'), agent: true),
      AnswerGap.tools,
    );

    final browser = BrowserTextModel();
    addTearDown(browser.dispose);
    const web = PlaygroundSettings.browser();
    final qwen = web.copyWith(browserModel: 'qwen3_0_6b');
    final smolWeb = web.copyWith(browserModel: 'smollm2_135m_instruct_web');
    expect(gap(web, browser: browser), AnswerGap.model);
    expect(gap(smolWeb, browser: browser, agent: true), AnswerGap.tools);
    expect(gap(qwen, browser: browser, agent: true), AnswerGap.model);
    browser.state = BrowserModelState.loaded;
    expect(gap(qwen, browser: browser, agent: true), isNull);
    expect(
      gap(server.copyWith(model: ''), browser: browser, agent: true),
      isNull,
      reason: "the browser's client leaves the model to the server",
    );

    var picked = answerSource(server, browser: browser);
    expect(
      (picked.localModel, picked.inBrowser, picked.source.baseUrl),
      (null, false, 'http://e'),
      reason: 'a loaded model does not take the place of the chosen server',
    );
    picked = answerSource(qwen, browser: browser);
    expect(
      (picked.localModel, picked.inBrowser, picked.source.baseUrl),
      ('qwen3_0_6b', true, null),
    );
    picked = answerSource(
      here.withModel('qwen3_0_6b-dml', '/m/qwen3_0_6b-dml'),
    );
    expect(
      (picked.localModel, picked.source.modelDir, picked.source.provider),
      ('qwen3_0_6b-dml', '/m/qwen3_0_6b-dml', 'dml'),
    );
  });

  testWidgets('in a low card a long question scrolls above its run', (
    tester,
  ) async {
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    addTearDown(tester.platformDispatcher.clearAllTestValues);
    const settings = PlaygroundSettings(baseUrl: 'http://e', model: 'm');
    for (final double width in const <double>[360, 900]) {
      for (final double scale in const <double>[1, 1.3, 2]) {
        tester.view.physicalSize = Size(width, PageStage.least);
        tester.platformDispatcher.textScaleFactorTestValue = scale;
        final agent = AgentModeController(
          actHost: _FakeHost(),
          bridge: _FakeBridge(),
          defaults: () => _options,
        );
        addTearDown(agent.dispose);
        final source = answerSource(settings);
        await tester.pumpWidget(const SizedBox());
        await tester.pumpWidget(
          _app(
            AgentPanel(
              controller: agent,
              settings: settings,
              source: source,
              start: const SizedBox(),
            ),
            locale: const Locale('fr'),
          ),
        );
        agent.run('Is the camera running? ' * 9, source, settings);
        await tester.pump();
        for (final int lines in const <int>[0, 9]) {
          await tester.enterText(find.byType(TextField), 'line\n' * lines);
          await tester.pump();
          expect(
            tester.takeException(),
            isNull,
            reason: '$width wide, text x$scale, $lines lines',
          );
        }
      }
    }
  });

  testWidgets(
    'the panel names the endpoint that answered and shows Approve on an act',
    (tester) async {
      final bridge = _FakeBridge();
      final agent = AgentModeController(
        actHost: _FakeHost(),
        bridge: bridge,
        defaults: () => _options,
      );
      addTearDown(agent.dispose);
      const settings = PlaygroundSettings(baseUrl: 'http://e', model: 'm');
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
            body: scrolledPage(
              AgentPanel(
                controller: agent,
                settings: settings,
                source: answerSource(settings),
                start: const Text('the start'),
              ),
            ),
          ),
        ),
      );
      expect(find.text('the start'), findsOneWidget);
      await tester.enterText(find.byType(TextField), 'lower the threshold');
      await tester.pump();
      await tester.tap(find.byTooltip('Send'));
      await tester.pump();
      expect(find.text('the start'), findsNothing);
      expect(find.text('lower the threshold'), findsOneWidget);
      expect(bridge.source?.baseUrl, 'http://e');
      expect(find.text('Answered by the server http://e (m)'), findsOneWidget);
      bridge.events
        ..add(
          _item(
            AgentEventKind.toolCall,
            callId: 'a',
            name: 'stop_camera',
            arguments: '{}',
            needsApproval: true,
          ),
        )
        ..add(_item(AgentEventKind.approvalNeeded, callId: 'a'));
      await tester.pump();
      await tester.pump();
      final approve = find.text('Approve');
      expect(approve, findsOneWidget);
      await tester.tap(approve);
      await tester.pump();
      expect(
        bridge.log,
        containsAllInOrder(<String>[
          'approve a',
          'result a true {"stopped":false}',
        ]),
      );
      await bridge.events.close();
      await tester.pump();
      expect(agent.running, isFalse);
      agent.clear();
      await tester.pump();
      expect(find.text('the start'), findsOneWidget);
    },
  );

  const Map<String, String> unchecked = <String, String>{
    'de': 'Das Modell hat nicht nachgesehen. Die Antwort kann erfunden sein.',
    'en': 'The model did not look anything up. The answer may be made up.',
    'fr': "Le modèle n'a rien vérifié. La réponse peut être inventée.",
  };

  /// Asks in [language], lets the loop send [events] and end, and gives the note back.
  Future<Finder> asked(
    WidgetTester tester,
    String language,
    List<AgentEventItem> events, {
    PlaygroundSettings settings = const PlaygroundSettings(
      baseUrl: 'http://e',
      model: 'm',
    ),
  }) async {
    final bridge = _FakeBridge();
    final agent = AgentModeController(
      actHost: _FakeHost(),
      bridge: bridge,
      defaults: () => _options,
    );
    addTearDown(agent.dispose);
    final source = answerSource(settings);
    await tester.pumpWidget(
      _app(
        AgentPanel(
          controller: agent,
          settings: settings,
          source: source,
          start: const Text('the start'),
        ),
        locale: Locale(language),
      ),
    );
    agent.run('?', source, settings);
    events.forEach(bridge.events.add);
    await tester.pump();
    await tester.pump();
    final Finder note = find.text(unchecked[language]!);
    expect(note, findsNothing, reason: 'the run goes on');
    await tester.runAsync(bridge.events.close);
    await tester.pump();
    expect(agent.running, isFalse);
    return note;
  }

  for (final String language in unchecked.keys) {
    testWidgets(
      'an answer no tool stands behind says so in $language, right below it',
      (tester) async {
        final SemanticsHandle semantics = tester.ensureSemantics();
        final Finder note = await asked(tester, language, <AgentEventItem>[
          _item(AgentEventKind.piece, text: 'Die Kamera läuft aktiv.'),
        ]);
        expect(note, findsOneWidget);
        final Finder answer = find.textContaining(
          'Die Kamera läuft aktiv.',
          findRichText: true,
        );
        expect(
          tester.getTopLeft(note).dy - tester.getBottomLeft(answer).dy,
          inInclusiveRange(0, 40),
        );
        expect(find.bySemanticsLabel(unchecked[language]!), findsOneWidget);
        expect(
          tester
              .widget<StatusNotice>(
                find.ancestor(of: note, matching: find.byType(StatusNotice)),
              )
              .tone,
          isNot(StatusTone.error),
        );
        semantics.dispose();
      },
    );

    testWidgets('one tool call is enough for no such note in $language', (
      tester,
    ) async {
      final Finder note = await asked(tester, language, <AgentEventItem>[
        _item(AgentEventKind.piece, text: 'Ich sehe nach.'),
        _item(
          AgentEventKind.toolCall,
          callId: 'r',
          name: 'webcam_status',
          arguments: '{}',
        ),
        _item(AgentEventKind.piece, text: 'Die Kamera ist aus.'),
      ]);
      expect(find.text('webcam_status'), findsOneWidget);
      expect(note, findsNothing);
    });
  }

  testWidgets(
    'the note holds for a model on this device, and needs an answer',
    (tester) async {
      const here = PlaygroundSettings(
        kind: PlaygroundSourceKind.local,
        modelDir: '/m/qwen3_0_6b-cpu',
      );
      final AgentEventItem done = _item(
        AgentEventKind.done,
        finish: 'cancelled',
      );
      expect(
        await asked(tester, 'en', <AgentEventItem>[
          _item(AgentEventKind.piece, text: 'It runs'),
        ], settings: here),
        findsOneWidget,
      );
      for (final String words in <String>['', ' \n']) {
        expect(
          await asked(tester, 'en', <AgentEventItem>[
            _item(AgentEventKind.piece, text: words),
            done,
          ], settings: here),
          findsNothing,
          reason: 'nothing was answered',
        );
      }
    },
  );

  testWidgets(
    'the note also follows words that a stop, a limit or an error cut off, and goes with the next question',
    (tester) async {
      final bridge = _FakeBridge();
      final agent = AgentModeController(
        actHost: _FakeHost(),
        bridge: bridge,
        defaults: () => _options,
      );
      addTearDown(agent.dispose);
      const settings = PlaygroundSettings(baseUrl: 'http://e', model: 'm');
      final source = answerSource(settings);
      await tester.pumpWidget(
        _app(
          AgentPanel(
            controller: agent,
            settings: settings,
            source: source,
            start: const Text('the start'),
          ),
          locale: const Locale('en'),
        ),
      );
      final Finder note = find.text(unchecked['en']!);
      AgentEventItem done(String finish) =>
          _item(AgentEventKind.done, finish: finish);
      const failed = AgentEventItem(
        kind: AgentEventKind.failed,
        needsApproval: false,
        failureKind: 'endpoint',
        message: 'gone',
      );
      for (final (AgentEventItem end, String words, bool looked)
          in <(AgentEventItem, String, bool)>[
            (done('cancelled'), 'The camera is', false),
            (done('stop'), 'The camera is off.', true),
            (failed, 'The camera is', false),
            (failed, '', false),
            (failed, 'The camera is', true),
            (done('length'), 'The camera is', false),
            (done('budget'), 'The camera is', false),
          ]) {
        bridge.events = StreamController<AgentEventItem>();
        agent.run('?', source, settings);
        await tester.pump();
        expect(note, findsNothing, reason: 'the next question');
        if (looked) {
          bridge.events.add(
            _item(
              AgentEventKind.toolCall,
              callId: 'r',
              name: 'webcam_status',
              arguments: '{}',
            ),
          );
        }
        bridge.events.add(_item(AgentEventKind.piece, text: words));
        await tester.pump();
        await tester.pump();
        expect(note, findsNothing, reason: 'the run goes on');
        bridge.events.add(end);
        await tester.runAsync(bridge.events.close);
        await tester.pump();
        expect(agent.running, isFalse);
        expect(
          note,
          words.isEmpty || looked ? findsNothing : findsOneWidget,
          reason: '${end.finish ?? end.failureKind}, "$words", tool: $looked',
        );
      }
    },
  );

  testWidgets(
    'the run goes on while the chat shows, and comes back whole with its question still open',
    (tester) async {
      final bridge = _FakeBridge();
      final host = _FakeHost();
      final agent = AgentModeController(
        actHost: host,
        bridge: bridge,
        defaults: () => _options,
      );
      addTearDown(agent.dispose);
      addTearDown(() => aiModeShown.value = AiMode.chat);
      Future<void> show(String mode) async {
        await tester.tap(find.text(mode));
        await tester.pump();
        await tester.pump();
        expect(tester.takeException(), isNull);
      }

      Finder said(String words) =>
          find.textContaining(words, findRichText: true);
      await tester.pumpWidget(
        _app(AiPlaygroundView(controller: _served(), agent: agent)),
      );
      await show('Agent');
      await tester.tap(find.text('Is the camera running?'));
      bridge.events.add(_item(AgentEventKind.piece, text: 'It runs. '));
      await tester.pump();
      await tester.pump();
      expect(said('It runs.'), findsOneWidget);

      await show('Chat');
      expect(said('It runs.'), findsNothing);
      bridge.events
        ..add(_item(AgentEventKind.piece, text: 'I stop it.'))
        ..add(
          _item(
            AgentEventKind.toolCall,
            callId: 'a',
            name: 'stop_camera',
            arguments: '{}',
            needsApproval: true,
          ),
        )
        ..add(_item(AgentEventKind.approvalNeeded, callId: 'a'));
      await tester.pump();
      await show('Agent');
      expect(said('It runs. I stop it.'), findsOneWidget);
      expect(find.text('Is the camera running?'), findsOneWidget);
      await tester.ensureVisible(find.text('Approve'));
      await tester.tap(find.text('Approve'));
      await tester.pump();
      expect(host.did, <String>['stop']);

      await show('Chat');
      await show('Agent');
      expect(find.text('Approve'), findsNothing, reason: 'it is answered');
      bridge.events
        ..add(
          AgentEventItem(
            kind: AgentEventKind.toolResult,
            callId: 'a',
            needsApproval: false,
            ok: true,
            contentJson: '{"stopped":true}',
          ),
        )
        ..add(_item(AgentEventKind.done, finish: 'stop'));
      await tester.runAsync(bridge.events.close);
      await tester.pump();
      expect(agent.running, isFalse);
      await show('Chat');
      await show('Agent');
      expect(said('It runs. I stop it.'), findsOneWidget);
      expect(find.textContaining('"stopped": true'), findsOneWidget);
      expect(find.text('Finished'), findsOneWidget);
      expect(host.did, <String>['stop']);
      expect(bridge.log.where((l) => l == 'run'), hasLength(1));
    },
  );

  test('the Agent tab is offered on Linux, Windows and the web, and on Android with local text', () {
    expect(
      <bool>[
        for (final platform in <TargetPlatform>[
          TargetPlatform.linux,
          TargetPlatform.windows,
          TargetPlatform.android,
        ])
          agentTabOffered(
            web: false,
            platform: platform,
            localText: () => platform == TargetPlatform.linux
                ? throw StateError('the bridge is not asked off Android')
                : false,
          ),
        agentTabOffered(
          web: false,
          platform: TargetPlatform.android,
          localText: () => true,
        ),
        agentTabOffered(
          web: true,
          platform: TargetPlatform.linux,
          localText: () => false,
        ),
        agentTabOffered(
          web: true,
          platform: TargetPlatform.android,
          localText: () => false,
        ),
      ],
      <bool>[true, true, false, true, true, true],
    );
  });

  testWidgets('the page switches from the chat to the agent tab', (
    tester,
  ) async {
    final playground = _served();
    final agent = AgentModeController(
      actHost: _FakeHost(),
      bridge: _FakeBridge(),
      defaults: () => _options,
    );
    addTearDown(agent.dispose);
    addTearDown(() => aiModeShown.value = AiMode.chat);
    await tester.pumpWidget(
      _app(AiPlaygroundView(controller: playground, agent: agent)),
    );
    expect(find.text('Ask the agent'), findsNothing);
    await tester.tap(find.text('Agent'));
    await tester.pump();
    expect(aiModeShown.value, AiMode.agent);
    expect(find.text('Ask the agent'), findsOneWidget);
    expect(
      find.text('Answers come from the server http://e (m).'),
      findsOneWidget,
    );
    expect(find.text('New conversation'), findsNothing);
    await tester.tap(find.text('Is the camera running?'));
    await tester.pump();
    expect((agent.running, agent.question), (true, 'Is the camera running?'));
    // It stands below the card, which fills a window this low.
    await tester.ensureVisible(find.text('New conversation'));
    await tester.tap(find.text('New conversation'));
    await tester.pump();
    expect((agent.running, agent.session), (false, null));
    expect(find.text('Ask the agent'), findsOneWidget);
  });
}
