import 'package:anthology/Widgets/Status/status_widgets.dart';
import 'package:anthology/Layout/ResponsiveDesign/single_page.dart';
import 'package:anthology/Pages/Footer/footer.dart';
import 'package:anthology/Widgets/Chat/chat_panel.dart';
import 'package:anthology/app_attributes.dart';
import 'package:flutter/foundation.dart'
    show TargetPlatform, defaultTargetPlatform, kIsWeb;
import 'package:material_ui/material_ui.dart';
import 'package:omni_accelerant/Pages/AiPlaygroundPage/agent/agent_panel.dart';
import 'package:omni_accelerant/Pages/AiPlaygroundPage/agent/agent_session.dart';
import 'package:omni_accelerant/Pages/AiPlaygroundPage/ai_playground_controller.dart';
import 'package:omni_accelerant/Pages/AiPlaygroundPage/browser_model_panel.dart';
import 'package:omni_accelerant/Pages/AiPlaygroundPage/browser_text_model.dart';
import 'package:omni_accelerant/Pages/AiPlaygroundPage/native_model_panel.dart';
import 'package:omni_accelerant/Pages/AiPlaygroundPage/native_model_store.dart';
import 'package:omni_accelerant/Pages/AiPlaygroundPage/playground_settings.dart';
import 'package:omni_accelerant/Pages/AiPlaygroundPage/playground_settings_store.dart';
import 'package:omni_accelerant/Pages/AiPlaygroundPage/text_failure.dart';
import 'package:omni_accelerant/Pages/ImageDetectionPage/image_detection_page.dart';
import 'package:omni_accelerant/Pages/SpeechToTextPage/speech_to_text_page.dart';
import 'package:omni_accelerant/l10n/app_localizations.dart';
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

/// Whether the AI page offers its Agent tab: the web runs the loop in its worker, Android once its APK carries the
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
  Widget build(BuildContext context) => SinglePage(
    footer: widget.footer,
    appAttributes: widget.appAttributes,
    showMediumSizeLayout: widget.appAttributes.showMediumSizeLayout,
    showLargeSizeLayout: widget.appAttributes.showLargeSizeLayout,
    children: <Widget>[
      const ImageDetectionLink(),
      const SpeechToTextLink(),
      Padding(
        padding: const EdgeInsets.all(16),
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 900),
            child: AiPlaygroundView(
              controller: _controller,
              models: _models,
              agent: _agent,
            ),
          ),
        ),
      ),
    ],
  );
}

/// The settings above the conversation; [AiPlaygroundPage] puts it in the app's page frame.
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

  /// The last round's failure: a typed one by name, anything else as its message.
  Widget _failure(BuildContext context, AppLocalizations l10n) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 8),
    child: StatusNotice.error(switch (controller.failure) {
      final TextFailure failure => describeTextFailure(failure, l10n),
      null => l10n.aiError(controller.error!),
    }),
  );

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    return AnimatedBuilder(
      animation: Listenable.merge(<Listenable?>[
        controller,
        controller.client.browser,
        models,
        agent,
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
        final agentMode = agent?.shown ?? false;
        // The agent takes its model from the panel's downloads whatever the chat's source is.
        final agentModels =
            agentMode &&
            store != null &&
            browser == null &&
            controller.client.localAvailable;
        // The agent's local model, when it runs one: its name goes on the chip.
        final String? agentModel = agentModels
            ? agentSource(
                controller.settings,
                store,
                localAvailable: controller.client.localAvailable,
                browser: browser,
              ).localModel
            : null;
        final noModel =
            !agentMode && onDevice && controller.settings.modelDir.isEmpty;
        // The web's agent runs on the browser's model once it is loaded and on the endpoint until then.
        final browserPanel = browser != null && (inBrowser || agentMode);
        // Either local model answers only once it is there; the agent falls back to the endpoint meanwhile.
        final waiting =
            (browserPanel && !browser.loaded && !agentMode) || noModel;
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            Text(
              l10n.aiPlaygroundTitle,
              style: Theme.of(context).textTheme.headlineSmall,
            ),
            // GenAI never falls back, so the chosen provider is the one that runs.
            if (genAi || agentModels)
              Align(
                alignment: Alignment.centerLeft,
                child: ExecutionProviderChip(
                  engine: genAi
                      ? _genAiEngine(controller.settings)
                      : agentModel == null
                      ? 'genai on ${controller.settings.provider}'
                      : 'genai on ${controller.settings.provider} · $agentModel',
                  textKey: const ValueKey<String>('textProvider'),
                ),
              ),
            if (agent case final AgentModeController agent)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 8),
                child: SegmentedButton<bool>(
                  key: const ValueKey<String>('aiMode'),
                  segments: <ButtonSegment<bool>>[
                    ButtonSegment(value: false, label: Text(l10n.aiModeChat)),
                    ButtonSegment(value: true, label: Text(l10n.aiModeAgent)),
                  ],
                  selected: <bool>{agentMode},
                  onSelectionChanged: (modes) => agent.show(modes.first),
                ),
              ),
            if (browserPanel)
              BrowserModelPanel(
                model: browser,
                backend: controller.settings.browserBackend,
                modelName: controller.settings.browserModel,
                onModel: (name) => controller.updateSettings(
                  controller.settings.copyWith(browserModel: name),
                ),
                busy: controller.busy || (agent?.running ?? false),
                onExample: agentMode ? null : controller.send,
              ),
            if (store != null && (onDevice || agentModels))
              NativeModelPanel(
                store: store,
                selected: controller.settings.modelDir,
                onUse: (dir) => controller.updateSettings(
                  controller.settings.copyWith(modelDir: dir),
                ),
              ),
            ExpansionTile(
              title: Text(l10n.aiSettings),
              children: <Widget>[
                PlaygroundSettingsForm(
                  key: ValueKey<int>(controller.restored),
                  controller: controller,
                  providers: providers,
                ),
              ],
            ),
            if (controller.failure != null || controller.error != null)
              _failure(context, l10n),
            if (waiting)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 8),
                child: Text(
                  noModel ? l10n.aiModelNone : l10n.aiBrowserLoadFirst,
                ),
              ),
            if (agent case final AgentModeController agent when agentMode)
              AgentPanel(
                controller: agent,
                settings: controller.settings,
                source: agentSource(
                  controller.settings,
                  store,
                  localAvailable: agentModels,
                  browser: browser,
                ),
                canRun:
                    browser == null ||
                    browser.loaded ||
                    controller.settings.baseUrl.isNotEmpty,
              )
            else ...<Widget>[
              SizedBox(
                height: 520,
                child: Card(
                  child: ChatPanel(
                    messages: controller.messages,
                    onSend: (text) => waiting ? null : controller.send(text),
                    onStop: controller.stop,
                    busy: controller.busy,
                  ),
                ),
              ),
              Align(
                alignment: Alignment.centerRight,
                child: TextButton.icon(
                  onPressed: controller.messages.isEmpty
                      ? null
                      : controller.clear,
                  icon: const Icon(Icons.restart_alt),
                  label: Text(l10n.aiClear),
                ),
              ),
            ],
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
            label: l10n.aiProvider,
            probeTooltip: l10n.epProbe,
            probeOnShow: true,
            onChanged: (v) => _set(controller.settings.copyWith(provider: v)),
          ),
        ),
      ),
    ] else if (!inBrowser) ...<Widget>[
      _field(
        l10n.aiBaseUrl,
        s.baseUrl,
        (v) => _set(s.copyWith(baseUrl: v.trim())),
      ),
      _field(l10n.aiModel, s.model, (v) => _set(s.copyWith(model: v.trim()))),
      _field(
        l10n.aiApiKey,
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
  ) => ExpansionTile(
    title: Text(l10n.aiAdvanced),
    children: <Widget>[
      _field(
        l10n.aiMaxTokens,
        '${s.maxNewTokens}',
        (v) =>
            _set(s.copyWith(maxNewTokens: int.tryParse(v) ?? s.maxNewTokens)),
      ),
      Text('${l10n.aiTemperature}: ${s.temperature.toStringAsFixed(2)}'),
      Slider(
        value: s.temperature,
        max: 1.5,
        divisions: 30,
        onChanged: (v) => _set(s.copyWith(temperature: v)),
      ),
      _field(
        l10n.aiTopK,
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
        l10n.aiSeed,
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
                label: Text(l10n.aiSourceEndpoint),
              ),
              ButtonSegment(
                value: PlaygroundSourceKind.local,
                label: Text(l10n.aiSourceLocal),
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
            l10n.aiSystemPrompt,
            s.systemPrompt,
            (v) => _set(s.copyWith(systemPrompt: v)),
          ),
          _advanced(l10n, s, inBrowser),
          _field(
            l10n.aiJsonSchema,
            s.jsonSchema,
            (v) => _set(s.copyWith(jsonSchema: v.trim())),
            lines: 4,
          ),
          _field(
            l10n.aiStop,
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
