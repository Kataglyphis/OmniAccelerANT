import 'package:anthology/Widgets/stage_start.dart';
import 'package:anthology/Widgets/Status/status_widgets.dart';
import 'package:anthology/Pages/Footer/footer.dart';
import 'package:anthology/Widgets/Chat/chat_panel.dart';
import 'package:anthology/Widgets/Scroll/details_tile.dart';
import 'package:anthology/app_attributes.dart';
import 'package:flutter/foundation.dart'
    show TargetPlatform, defaultTargetPlatform, kIsWeb;
import 'package:material_ui/material_ui.dart';
import 'package:omni_accelerant/Pages/AiPlaygroundPage/agent/agent_panel.dart';
import 'package:omni_accelerant/Pages/AiPlaygroundPage/agent/agent_session.dart';
import 'package:omni_accelerant/Pages/AiPlaygroundPage/ai_page_frame.dart';
import 'package:omni_accelerant/Pages/AiPlaygroundPage/ai_playground_controller.dart';
import 'package:omni_accelerant/Pages/AiPlaygroundPage/ai_start.dart';
import 'package:omni_accelerant/Pages/AiPlaygroundPage/browser_model_panel.dart';
import 'package:omni_accelerant/Pages/AiPlaygroundPage/browser_text_model.dart';
import 'package:omni_accelerant/Pages/AiPlaygroundPage/native_model_panel.dart';
import 'package:omni_accelerant/Pages/AiPlaygroundPage/native_model_store.dart';
import 'package:omni_accelerant/Pages/AiPlaygroundPage/playground_settings.dart';
import 'package:omni_accelerant/Pages/AiPlaygroundPage/playground_settings_store.dart';
import 'package:omni_accelerant/Pages/AiPlaygroundPage/text_failure.dart';
import 'package:omni_accelerant/l10n/app_localizations.dart';
import 'package:omni_accelerant/l10n/shared_words.dart';
import 'package:omni_accelerant/src/inference/execution_providers.dart';
import 'package:omni_accelerant/src/inference/text_engine.dart';
import 'package:omni_accelerant/src/rust/api/text.dart';

/// The chat's GenAI engine, with the model directory's name when one is set.
String _genAiEngine(PlaygroundSettings settings) {
  final String engine = 'genai on ${settings.provider}';
  final String dir = settings.modelDir.trim();
  final String name =
      dir
          .split(RegExp(r'[\\/]'))
          .where((String part) => part.isNotEmpty)
          .lastOrNull ??
      '';
  return name.isEmpty ? engine : '$engine · $name';
}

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

  @override
  void dispose() {
    if (widget.controller == null) _controller.dispose();
    _models?.dispose();
    _agent?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AiPageFrame(
    footer: widget.footer,
    appAttributes: widget.appAttributes,
    children: <Widget>[
      AiPlaygroundView(controller: _controller, models: _models, agent: _agent),
    ],
  );
}

/// The conversation or the agent's run, and under it what belongs to it; [AiPlaygroundPage] puts it in the app's frame.
class AiPlaygroundView extends StatelessWidget {
  const AiPlaygroundView({
    super.key,
    required this.controller,
    this.models,
    this.agent,
    this.providers,
  });

  final AiPlaygroundController controller;

  /// What the provider picker offers; tests hand in a fake probe.
  final ExecutionProviders? providers;

  /// The agent mode; null where this build runs no agent loop.
  final AgentModeController? agent;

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

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    return AnimatedBuilder(
      animation: Listenable.merge(<Listenable?>[
        controller,
        controller.client.browser,
        models,
        agent,
        aiAgentShown,
      ]),
      builder: (context, _) {
        final browser = controller.client.browser;
        final inBrowser =
            browser != null &&
            controller.settings.kind == PlaygroundSourceKind.local;
        final store = models;
        final onDevice =
            store != null &&
            browser == null &&
            controller.settings.kind == PlaygroundSourceKind.local &&
            // Last: it asks the core, which the endpoint source never needs.
            controller.client.localAvailable;
        final genAi =
            browser == null &&
            controller.settings.kind == PlaygroundSourceKind.local &&
            controller.client.localAvailable;
        final agentMode = agent != null && aiAgentShown.value;
        // The agent takes its model from the panel's downloads whatever the chat's source is.
        final agentModels =
            agentMode &&
            store != null &&
            browser == null &&
            controller.client.localAvailable;
        final source = agentSource(
          controller.settings,
          store,
          localAvailable: agentModels,
          browser: browser,
        );
        final noModel =
            !agentMode && onDevice && controller.settings.modelDir.isEmpty;
        // The web's agent runs on the browser's model once it is loaded, whatever the chat's source is.
        final browserPanel = browser != null && (inBrowser || agentMode);
        // The chosen source answers only once its model is there.
        final String? closed = noModel
            ? l10n.shared.aiModelNone
            : inBrowser && !browser.loaded
            ? l10n.aiBrowserLoadFirst
            : null;
        final Widget? model = browserPanel
            ? BrowserModelPanel(
                model: browser,
                backend: controller.settings.browserBackend,
                modelName: controller.settings.browserModel,
                onModel: (name) => controller.updateSettings(
                  controller.settings.copyWith(browserModel: name),
                ),
                busy: controller.busy || (agent?.running ?? false),
                heading: !agentMode,
              )
            : store != null && (onDevice || agentModels)
            ? NativeModelPanel(
                store: store,
                selected: controller.settings.modelDir,
                onUse: (dir) => controller.updateSettings(
                  controller.settings.copyWith(modelDir: dir),
                ),
                heading: !agentMode,
              )
            : null;
        final started = agentMode
            ? agent!.session != null
            : controller.messages.isNotEmpty;
        final start = Column(
          mainAxisSize: MainAxisSize.min,
          spacing: 16,
          children: <Widget>[
            if (agentMode) AgentIntro(controller: agent!),
            ?model,
            if (closed == null) ...<Widget>[
              if (agentMode || model == null)
                StageStartNote(
                  l10n.shared.aiAnswersFrom(
                    agentSourceLabel(l10n, source, controller.settings),
                  ),
                ),
              ExamplePrompts(
                prompts: agentMode ? agentExamplePrompts : chatExamplePrompts,
                onSend: agentMode
                    ? (text) => agent!.run(text, source, controller.settings)
                    : controller.send,
              ),
            ],
          ],
        );
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: 12,
          children: <Widget>[
            AiPageHeader(
              mode: agentMode ? AiMode.agent : AiMode.chat,
              agent: agent != null,
            ),
            // GenAI never falls back, so the chosen provider is the one that runs.
            if (genAi || agentModels)
              Align(
                alignment: Alignment.centerLeft,
                child: ExecutionProviderChip(
                  engine: genAi
                      ? _genAiEngine(controller.settings)
                      : source.localModel == null
                      ? 'genai on ${controller.settings.provider}'
                      : 'genai on ${controller.settings.provider} · ${source.localModel}',
                  textKey: const ValueKey<String>('textProvider'),
                ),
              ),
            if (controller.failure != null || controller.error != null)
              _failure(l10n),
            if (agentMode)
              AgentPanel(
                controller: agent!,
                settings: controller.settings,
                source: source,
                start: start,
                closed: closed,
              )
            else
              ConversationCard(
                child: ChatPanel(
                  messages: controller.messages,
                  onSend: controller.send,
                  onStop: controller.stop,
                  busy: controller.busy,
                  start: start,
                  closed: closed,
                ),
              ),
            if (started)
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
                // Before the first message the model stands in the conversation's place.
                if (started && model != null)
                  Padding(padding: const EdgeInsets.all(16), child: model),
                PlaygroundSettingsForm(
                  key: ValueKey<int>(controller.restored),
                  controller: controller,
                  providers: providers,
                ),
              ],
            ),
          ],
        );
      },
    );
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
  }) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 6),
    child: TextFormField(
      initialValue: value,
      obscureText: secret,
      minLines: lines,
      maxLines: lines,
      decoration: InputDecoration(
        labelText: label,
        border: const OutlineInputBorder(),
      ),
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
            probeOnShow: true,
            onChanged: (v) => _set(controller.settings.copyWith(provider: v)),
          ),
        ),
      ),
    ] else if (!inBrowser) ...<Widget>[
      _field(
        l10n.shared.aiBaseUrl,
        s.baseUrl,
        (v) => _set(s.copyWith(baseUrl: v.trim())),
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
          SegmentedButton<PlaygroundSourceKind>(
            segments: <ButtonSegment<PlaygroundSourceKind>>[
              ButtonSegment(
                value: PlaygroundSourceKind.endpoint,
                label: Text(l10n.shared.aiSourceEndpoint),
              ),
              ButtonSegment(
                value: PlaygroundSourceKind.local,
                label: Text(l10n.shared.aiSourceLocal),
                enabled: local,
              ),
            ],
            selected: <PlaygroundSourceKind>{s.kind},
            onSelectionChanged: (kinds) => _set(s.copyWith(kind: kinds.first)),
          ),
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
            l10n.shared.aiJsonSchema,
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
