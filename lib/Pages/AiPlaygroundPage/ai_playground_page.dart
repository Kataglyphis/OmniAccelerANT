import 'package:anthology/Widgets/Status/status_widgets.dart';
import 'package:anthology/Pages/Footer/footer.dart';
import 'package:anthology/Widgets/Chat/chat_panel.dart';
import 'package:anthology/Widgets/Scroll/details_tile.dart';
import 'package:anthology/Widgets/stage_start.dart';
import 'package:anthology/app_attributes.dart';
import 'package:flutter/foundation.dart'
    show TargetPlatform, defaultTargetPlatform, kIsWeb;
import 'package:material_ui/material_ui.dart';
import 'package:omni_accelerant/Pages/AiPlaygroundPage/agent/agent_panel.dart';
import 'package:omni_accelerant/Pages/AiPlaygroundPage/agent/agent_session.dart';
import 'package:omni_accelerant/Pages/AiPlaygroundPage/ai_page_frame.dart';
import 'package:omni_accelerant/Pages/AiPlaygroundPage/ai_playground_controller.dart';
import 'package:omni_accelerant/Pages/AiPlaygroundPage/ai_start.dart';
import 'package:omni_accelerant/Pages/AiPlaygroundPage/answer_source.dart';
import 'package:omni_accelerant/Pages/AiPlaygroundPage/browser_model_panel.dart';
import 'package:omni_accelerant/Pages/AiPlaygroundPage/browser_text_model.dart';
import 'package:omni_accelerant/Pages/AiPlaygroundPage/dictation_controls.dart';
import 'package:omni_accelerant/Pages/AiPlaygroundPage/files/files_panel.dart';
import 'package:omni_accelerant/Pages/AiPlaygroundPage/language_models.dart';
import 'package:omni_accelerant/Pages/AiPlaygroundPage/native_model_panel.dart';
import 'package:omni_accelerant/Pages/AiPlaygroundPage/native_model_store.dart';
import 'package:omni_accelerant/Pages/AiPlaygroundPage/playground_settings.dart';
import 'package:omni_accelerant/Pages/AiPlaygroundPage/playground_settings_store.dart';
import 'package:omni_accelerant/Pages/AiPlaygroundPage/server_start.dart';
import 'package:omni_accelerant/Pages/AiPlaygroundPage/text_failure.dart';
import 'package:omni_accelerant/app_target.dart';
import 'package:omni_accelerant/l10n/app_localizations.dart';
import 'package:omni_accelerant/l10n/shared_words.dart';
import 'package:omni_accelerant/src/inference/execution_providers.dart';
import 'package:omni_accelerant/src/inference/text_engine.dart';
import 'package:omni_accelerant/src/knowledge/knowledge_controller.dart';
import 'package:omni_accelerant/src/rust/api/text.dart';
import 'package:omni_accelerant/src/rust/api/text_models.dart';
import 'package:omni_accelerant/src/speech/dictation.dart';

/// Whether the assistant offers its Agent tab: the web runs the loop in its worker, Android once its APK carries the
/// chain GenAI ([localText], TP-W2.4). [localText] asks the bridge, so it runs on Android only.
bool agentTabOffered({
  required bool web,
  required TargetPlatform platform,
  required bool Function() localText,
}) => web || platform != TargetPlatform.android || localText();

/// Chat with a language model: the chain GenAI on Linux and Windows, SmolLM2 in the browser on the web, or any OpenAI-compatible endpoint.
class AiPlaygroundPage extends StatefulWidget {
  const AiPlaygroundPage({
    super.key,
    required this.appAttributes,
    required this.footer,
    this.controller,
  });

  final AppAttributes appAttributes;
  final Footer footer;

  /// Injected by widget tests; production owns its controller.
  final AiPlaygroundController? controller;

  @override
  State<AiPlaygroundPage> createState() => _AiPlaygroundPageState();
}

class _AiPlaygroundPageState extends State<AiPlaygroundPage> {
  late final AiPlaygroundController _controller =
      widget.controller ??
      (AiPlaygroundController(store: defaultPlaygroundSettingsStore())
        ..restore());

  /// Natively the lock's models; the web loads its own in the browser's worker.
  late final NativeModelStore? _models = kIsWeb ? null : NativeModelStore();

  late final AgentModeController? _agent =
      agentTabOffered(
        web: kIsWeb,
        platform: defaultTargetPlatform,
        localText: () => _controller.client.localAvailable,
      )
      ? switch (_controller.client.browser) {
          final BrowserTextModel browser => AgentModeController(
            bridge: BrowserAgentBridge(browser),
          ),
          null => AgentModeController(),
        }
      : null;

  late final FilesMode? _files = filesModeAvailableFor(currentAppTarget)
      ? FilesMode(KnowledgeController.instance)
      : null;

  final ChatDraft _draft = ChatDraft();

  late final Dictation? _dictation = speechToTextAvailable()
      ? Dictation(draft: _draft)
      : null;

  @override
  void dispose() {
    _dictation?.dispose();
    _draft.dispose();
    if (widget.controller == null) _controller.dispose();
    _files?.dispose();
    _models?.dispose();
    _agent?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AiPageFrame(
    footer: widget.footer,
    appAttributes: widget.appAttributes,
    children: <Widget>[
      AiPlaygroundView(
        controller: _controller,
        models: _models,
        agent: _agent,
        files: _files,
        draft: _draft,
        dictation: _dictation,
      ),
    ],
  );
}

/// The conversation, the agent's run or the user's files, and under it what belongs to it; [AiPlaygroundPage] puts it in
/// the app's frame.
class AiPlaygroundView extends StatelessWidget {
  const AiPlaygroundView({
    super.key,
    required this.controller,
    this.models,
    this.agent,
    this.files,
    this.providers,
    this.draft,
    this.dictation,
  });

  final AiPlaygroundController controller;

  /// What the provider picker offers; tests hand in a fake probe.
  final ExecutionProviders? providers;

  /// The agent mode; null where this build runs no agent loop.
  final AgentModeController? agent;

  /// The user's own files; null where this build keeps no index of them.
  final FilesMode? files;

  /// The words in the text field, which stay when the mode changes.
  final ChatDraft? draft;

  /// The microphone of the text field; null where this build writes down no speech.
  final Dictation? dictation;

  /// The downloadable models a native local source runs; null on the web and where no test hands one in.
  final NativeModelStore? models;

  /// The last round's failure: a typed one in words with the core's own small under them, anything else as its message.
  Widget _failure(AppLocalizations l10n) => switch (controller.failure) {
    final TextFailure failure => StatusNotice.error(
      describeFailedTurn(failure, l10n),
      icon: Icons.error_outline,
      detail: failure.message,
    ),
    null => StatusNotice.error(
      l10n.aiError(controller.error!),
      icon: Icons.error_outline,
    ),
  };

  Widget _settingsNotice(AppLocalizations l10n, SettingsFailure failure) =>
      StatusNotice.error(
        failure.saving ? l10n.aiSettingsUnsaved : l10n.aiSettingsUnread,
        icon: Icons.error_outline,
        detail: failure.detail,
      );

  ChatInputExtras? get _extras => switch ((draft, dictation)) {
    (null, _) => null,
    (final ChatDraft draft, null) => ChatInputExtras(draft: draft),
    (final ChatDraft draft, final Dictation dictation) => ChatInputExtras(
      draft: draft,
      tool: DictationButton(dictation: dictation),
      note: dictation.state.tells ? DictationNote(dictation: dictation) : null,
    ),
  };

  void _set(PlaygroundSettings next) => controller.updateSettings(next);

  void _useHere() {
    if (controller.settings.kind == PlaygroundSourceKind.local) return;
    _set(controller.settings.copyWith(kind: PlaygroundSourceKind.local));
  }

  /// Saves only a change: a page that opens writes nothing.
  void _useModel(TextModelEntry model, String dir) {
    final PlaygroundSettings now = controller.settings;
    final PlaygroundSettings next = now.withModel(model.name, dir);
    if ((next.modelDir, next.provider) != (now.modelDir, now.provider)) {
      _set(next);
    }
  }

  String? _closed(AppLocalizations l10n, AnswerGap? gap) => switch (gap) {
    AnswerGap.model => switch (controller.client.browser) {
      BrowserTextModel(state: BrowserModelState.loading) => l10n.aiModelComing,
      null when models?.downloading != null => l10n.aiModelComing,
      null => l10n.shared.aiModelNone,
      _ => l10n.aiBrowserLoadFirst,
    },
    AnswerGap.server => l10n.aiServerFirst,
    AnswerGap.tools => l10n.aiAgentOtherModel,
    null => null,
  };

  /// What fills [gap], and without one the models of the chosen source; null for a server that is named.
  Widget? _model(AppLocalizations l10n, AnswerGap? gap, bool agentMode) {
    final PlaygroundSettings settings = controller.settings;
    final bool local = settings.kind == PlaygroundSourceKind.local;
    final BrowserTextModel? browser = controller.client.browser;
    final NativeModelStore? store = models;
    final bool busy = controller.busy || (agent?.running ?? false);
    if (gap == AnswerGap.server) return _server(l10n.aiServerAsk, settings);
    if (!local && gap == null) return null;
    if (browser != null) {
      return gap == AnswerGap.tools
          ? _browserModelForAgent(l10n, browser, busy)
          : BrowserModelPanel(
              model: browser,
              backend: settings.browserBackend,
              modelName: settings.browserModel,
              names: agentMode ? _browserModelsForAgent : browserTextModels,
              onModel: (name) => _set(settings.copyWith(browserModel: name)),
              busy: busy,
              heading: !agentMode,
            );
    }
    if (store != null && controller.client.localAvailable) {
      return _modelsHere(store, forAgent: agentMode, heading: !agentMode);
    }
    return gap == null ? null : _server(l10n.aiServerOtherModel, settings);
  }

  Widget _modelsHere(
    NativeModelStore store, {
    required bool forAgent,
    required bool heading,
  }) => NativeModelPanel(
    store: store,
    selected: controller.settings.kind == PlaygroundSourceKind.local
        ? controller.settings.modelDir
        : null,
    onUse: _useModel,
    onChoose: _useHere,
    forAgent: forAgent,
    heading: heading,
  );

  Widget _server(String ask, PlaygroundSettings settings) => ServerStart(
    ask: ask,
    address: settings.baseUrl,
    model: settings.model,
    onUse: controller.useServer,
  );

  static final List<String> _browserModelsForAgent = <String>[
    ...browserTextModels.where(modelCallsTools),
  ];

  Widget _browserModelForAgent(
    AppLocalizations l10n,
    BrowserTextModel browser,
    bool busy,
  ) => Wrap(
    alignment: WrapAlignment.center,
    spacing: 8,
    children: <Widget>[
      for (final String name in _browserModelsForAgent)
        FilledButton(
          onPressed: busy || browser.state == BrowserModelState.loading
              ? null
              : () => _set(
                  controller.settings.copyWith(
                    kind: PlaygroundSourceKind.local,
                    browserModel: name,
                  ),
                ),
          child: Text(l10n.aiAgentUseModel(modelLabel(name))),
        ),
    ],
  );

  /// The middle of an empty conversation: what is missing, or who answers, unless it is [named] above, and questions to try.
  Widget _start(
    AppLocalizations l10n, {
    required AnswerGap? gap,
    required bool agentMode,
    required AnswerSource source,
    required Widget? model,
    required bool named,
  }) {
    final PlaygroundSettings settings = controller.settings;
    return Column(
      mainAxisSize: MainAxisSize.min,
      spacing: 16,
      children: <Widget>[
        if (agentMode) AgentIntro(controller: agent!),
        if (gap == AnswerGap.tools)
          Text(
            l10n.aiAgentNoTools(
              modelLabel(
                settings.answeringModel(
                  browser: controller.client.browser != null,
                ),
              ),
            ),
            textAlign: TextAlign.center,
          ),
        ?model,
        if (gap == null) ...<Widget>[
          if (!named && (agentMode || model == null))
            StageStartNote(
              l10n.shared.aiAnswersFrom(answerSourceLabel(l10n, source)),
            ),
          ExamplePrompts(
            prompts: agentMode
                ? agentExamplePrompts(l10n)
                : chatExamplePrompts(l10n),
            onSend: agentMode
                ? (text) => agent!.run(text, source, settings)
                : controller.send,
          ),
        ],
      ],
    );
  }

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
    animation: Listenable.merge(<Listenable?>[
      controller,
      controller.client.browser,
      models,
      agent,
      dictation,
      aiModeShown,
    ]),
    builder: (context, _) {
      final l10n = AppLocalizations.of(context)!;
      final mode = switch (aiModeShown.value) {
        AiMode.agent when agent != null => AiMode.agent,
        AiMode.files when files != null => AiMode.files,
        _ => AiMode.chat,
      };
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: 12,
        children: <Widget>[
          AiPageHeader(mode: mode, agent: agent != null, files: files != null),
          if (controller.restoring)
            const ConversationCard(child: SizedBox.shrink())
          else
            ..._conversation(l10n, mode),
        ],
      );
    },
  );

  List<Widget> _conversation(AppLocalizations l10n, AiMode mode) {
    final agentMode = mode == AiMode.agent;
    final settings = controller.settings;
    final browser = controller.client.browser;
    final gap = answerGap(
      settings,
      localAvailable: () => controller.client.localAvailable,
      forAgent: agentMode,
      browser: browser,
    );
    final source = answerSource(settings, browser: browser);
    final closed = _closed(l10n, gap);
    final model = _model(l10n, gap, agentMode);
    final started = switch (mode) {
      AiMode.agent => agent!.session != null,
      AiMode.files => files!.chat.answers.isNotEmpty,
      _ => controller.messages.isNotEmpty,
    };
    final named =
        gap != AnswerGap.server &&
        !source.inBrowser &&
        (source.localModel ?? '').isNotEmpty;
    final start = _start(
      l10n,
      gap: gap,
      agentMode: agentMode,
      source: source,
      model: model,
      named: named,
    );
    // A notice above and a button below may change in one frame; the field must not start anew for that.
    final Key stage = ValueKey<AiMode>(mode);
    return <Widget>[
      if (named)
        Align(
          alignment: Alignment.centerLeft,
          child: ExecutionProviderChip(
            words: answerSourceLabel(l10n, source),
            // GenAI never falls back, so the chosen provider is the one that runs.
            engine: 'genai on ${settings.provider}',
            textKey: const ValueKey<String>('textProvider'),
          ),
        ),
      if (controller.settingsFailure case final SettingsFailure failure)
        _settingsNotice(l10n, failure),
      if (mode != AiMode.files &&
          (controller.failure != null || controller.error != null))
        _failure(l10n),
      if (mode == AiMode.files)
        FilesPanel(
          key: stage,
          files: files!,
          model: source.source,
          modelMissing: gap == null ? null : model,
          modelsHere: switch (models) {
            final NativeModelStore store
                when controller.client.localAvailable =>
              _modelsHere(store, forAgent: false, heading: false),
            _ => null,
          },
          extras: _extras,
        )
      else if (agentMode)
        AgentPanel(
          key: stage,
          controller: agent!,
          settings: settings,
          source: source,
          start: start,
          closed: closed,
          extras: _extras,
        )
      else
        ConversationCard(
          key: stage,
          child: ChatPanel(
            messages: controller.messages,
            onSend: controller.send,
            onStop: controller.stop,
            busy: controller.busy,
            start: start,
            closed: closed,
            extras: _extras,
          ),
        ),
      if (started && mode != AiMode.files)
        Align(
          alignment: Alignment.centerRight,
          child: TextButton.icon(
            onPressed: agentMode ? agent!.clear : controller.clear,
            icon: const Icon(Icons.restart_alt),
            label: Text(l10n.shared.aiClear),
          ),
        ),
      DetailsTile(
        title: l10n.shared.aiSettings,
        children: <Widget>[
          // Before the first message the model stands in the conversation's place; a server has its fields in the form.
          if (started && model != null && gap != AnswerGap.server)
            Padding(padding: const EdgeInsets.all(16), child: model),
          PlaygroundSettingsForm(
            key: ValueKey<int>(controller.restored),
            controller: controller,
            providers: providers,
          ),
        ],
      ),
    ];
  }
}

/// The source and generation settings; each change applies to the next message.
class PlaygroundSettingsForm extends StatelessWidget {
  const PlaygroundSettingsForm({
    super.key,
    required this.controller,
    this.providers,
  });

  final AiPlaygroundController controller;

  /// GenAI's providers that load here; null takes the app's one probe.
  final ExecutionProviders? providers;

  void _set(PlaygroundSettings next) => controller.updateSettings(next);

  /// The bridge takes seeds up to 2^31 - 1; anything else keeps the last valid one.
  static int? _seed(String text) {
    final seed = int.tryParse(text);
    return seed != null && seed >= 0 && seed <= 0x7fffffff ? seed : null;
  }

  /// Top-k is a count of tokens; 0 keeps the whole vocabulary.
  static int? _topK(String text) {
    final k = int.tryParse(text);
    return k != null && k >= 0 ? k : null;
  }

  Widget _field(
    String label,
    String value,
    ValueChanged<String> changed, {
    bool secret = false,
    int lines = 1,
    FormFieldValidator<String>? refuse,
  }) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 6),
    child: TextFormField(
      initialValue: value,
      obscureText: secret,
      minLines: lines,
      maxLines: lines,
      decoration: InputDecoration(
        labelText: label,
        errorMaxLines: 3,
        border: const OutlineInputBorder(),
      ),
      autovalidateMode: AutovalidateMode.onUserInteraction,
      validator: refuse,
      onChanged: changed,
    ),
  );

  /// The local model's provider (its model comes from the download panel), or the endpoint's URL, model and key.
  List<Widget> _sourceFields(
    AppLocalizations l10n,
    PlaygroundSettings s,
    bool inBrowser,
  ) => <Widget>[
    if (s.kind == PlaygroundSourceKind.local && !inBrowser) ...<Widget>[
      Padding(
        padding: const EdgeInsets.symmetric(vertical: 6),
        child: Align(
          alignment: Alignment.centerLeft,
          child: ExecutionProviderPicker(
            providers: providers ?? ExecutionProviders.instance,
            offered: (p) => p.textProviders,
            value: s.provider,
            label: l10n.shared.aiProvider,
            probeTooltip: l10n.epProbe,
            autoLabel: l10n.cameraDeviceAutomatic,
            probeOnShow: true,
            onChanged: (v) => _set(controller.settings.copyWith(provider: v)),
          ),
        ),
      ),
    ] else if (!inBrowser) ...<Widget>[
      _field(
        l10n.aiServerAddress,
        s.baseUrl,
        // One that names no server is not kept: it could hold a password, and the chat would open for it.
        (v) => _set(s.copyWith(baseUrl: serverAddressOf(v) ?? '')),
        refuse: (v) => v!.trim().isEmpty || serverAddressOf(v) != null
            ? null
            : l10n.aiServerInvalid,
      ),
      _field(
        l10n.shared.aiModel,
        s.model,
        (v) => _set(s.copyWith(model: v.trim())),
      ),
      _field(
        l10n.shared.aiApiKey,
        s.apiKey,
        (v) => _set(s.copyWith(apiKey: v)),
        secret: true,
      ),
    ],
  ];

  /// Collapsed: the defaults suit a chat, and the knobs are for those who look for them.
  Widget _advanced(
    AppLocalizations l10n,
    PlaygroundSettings s,
    bool inBrowser,
  ) => DetailsTile(
    title: l10n.shared.aiAdvanced,
    children: <Widget>[
      _field(
        l10n.shared.aiMaxTokens,
        '${s.maxNewTokens}',
        (v) =>
            _set(s.copyWith(maxNewTokens: int.tryParse(v) ?? s.maxNewTokens)),
      ),
      Text('${l10n.shared.aiTemperature}: ${s.temperature.toStringAsFixed(2)}'),
      Slider(
        value: s.temperature,
        max: 1.5,
        divisions: 30,
        onChanged: (v) => _set(s.copyWith(temperature: v)),
      ),
      _field(
        l10n.shared.aiTopK,
        '${s.topK}',
        (v) => _set(s.copyWith(topK: _topK(v.trim()) ?? s.topK)),
      ),
      Text('${l10n.aiTopP}: ${s.topP.toStringAsFixed(2)}'),
      Slider(
        value: s.topP,
        min: 0.05,
        divisions: 19,
        onChanged: (v) => _set(s.copyWith(topP: v)),
      ),
      _field(
        l10n.shared.aiSeed,
        s.seed?.toString() ?? '',
        (v) => _set(
          v.trim().isEmpty
              ? s.copyWith(clearSeed: true)
              : s.copyWith(seed: _seed(v.trim()) ?? s.seed),
        ),
      ),
      if (inBrowser)
        DropdownButtonFormField<BrowserTextBackend>(
          initialValue: s.browserBackend,
          decoration: InputDecoration(labelText: l10n.aiBrowserBackend),
          items: <DropdownMenuItem<BrowserTextBackend>>[
            DropdownMenuItem(
              value: BrowserTextBackend.auto,
              child: Text(l10n.aiBrowserBackendAuto),
            ),
            DropdownMenuItem(
              value: BrowserTextBackend.webgpu,
              child: Text(l10n.aiBrowserBackendWebgpu),
            ),
            DropdownMenuItem(
              value: BrowserTextBackend.cpu,
              child: Text(l10n.aiBrowserBackendCpu),
            ),
          ],
          onChanged: (v) => _set(s.copyWith(browserBackend: v)),
        ),
    ],
  );

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final s = controller.settings;
    final local = controller.client.localAvailable;
    final inBrowser =
        controller.client.browser != null &&
        s.kind == PlaygroundSourceKind.local;
    return Padding(
      padding: const EdgeInsets.all(12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          Text(l10n.aiWhoAnswers),
          const SizedBox(height: 6),
          SegmentedButton<PlaygroundSourceKind>(
            segments: <ButtonSegment<PlaygroundSourceKind>>[
              ButtonSegment(
                value: PlaygroundSourceKind.endpoint,
                label: Text(l10n.aiSourceServer),
              ),
              ButtonSegment(
                value: PlaygroundSourceKind.local,
                label: Text(l10n.aiSourceDevice),
                enabled: local,
              ),
            ],
            selected: <PlaygroundSourceKind>{s.kind},
            onSelectionChanged: (kinds) => _set(s.copyWith(kind: kinds.first)),
          ),
          const SizedBox(height: 6),
          if (!local)
            Text(
              l10n.aiLocalUnavailable,
              style: Theme.of(context).textTheme.bodySmall,
            ),
          ..._sourceFields(l10n, s, inBrowser),
          _field(
            l10n.shared.aiSystemPrompt,
            s.systemPrompt,
            (v) => _set(s.copyWith(systemPrompt: v)),
          ),
          _advanced(l10n, s, inBrowser),
          _field(
            l10n.aiAnswerSchema,
            s.jsonSchema,
            (v) => _set(s.copyWith(jsonSchema: v.trim())),
            lines: 4,
          ),
          _field(
            l10n.shared.aiStop,
            s.stop.join('\n'),
            (v) => _set(
              s.copyWith(
                stop: v.split('\n').where((l) => l.isNotEmpty).toList(),
              ),
            ),
            lines: 2,
          ),
        ],
      ),
    );
  }
}
