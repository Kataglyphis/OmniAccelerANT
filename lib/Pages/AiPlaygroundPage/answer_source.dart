import 'package:omni_accelerant/Pages/AiPlaygroundPage/browser_text_model.dart';
import 'package:omni_accelerant/Pages/AiPlaygroundPage/language_models.dart';
import 'package:omni_accelerant/Pages/AiPlaygroundPage/playground_settings.dart';
import 'package:omni_accelerant/l10n/app_localizations.dart';
import 'package:omni_accelerant/src/rust/api/text.dart';

/// Who answers, in the chat and for the agent: a model on this device, the browser's, or a server.
typedef AnswerSource = ({
  TextSource source,
  String? localModel,
  bool inBrowser,
});

/// The source [settings] choose; nothing else, such as a model that is merely there, takes its place.
AnswerSource answerSource(
  PlaygroundSettings settings, {
  BrowserTextModel? browser,
}) {
  final bool local = settings.kind == PlaygroundSourceKind.local;
  return (
    source: settings.source(),
    localModel: local
        ? settings.answeringModel(browser: browser != null)
        : null,
    inBrowser: local && browser != null,
  );
}

/// [answers] in words: its model by name, or the server by its address.
String answerSourceLabel(AppLocalizations l10n, AnswerSource answers) {
  if (answers.localModel case final String name) {
    final String label = modelLabel(name);
    return answers.inBrowser
        ? l10n.aiAgentBrowser(label)
        : l10n.aiAgentLocal(label);
  }
  final String address = answers.source.baseUrl ?? '';
  final String model = answers.source.model ?? '';
  return l10n.aiAgentServer(model.isEmpty ? address : '$address ($model)');
}

/// Why nobody can answer yet.
enum AnswerGap {
  /// The model is not on this device yet, or the browser has not loaded it.
  model,

  /// No model runs on this device, and no server is named.
  server,

  /// The agent was asked for, and the chosen model cannot call its tools.
  tools,
}

/// What [settings] still lack before a question can be sent, to the agent if [forAgent]; null once somebody answers.
/// [localAvailable] asks the core, so only the local source calls it.
AnswerGap? answerGap(
  PlaygroundSettings settings, {
  required bool Function() localAvailable,
  required bool forAgent,
  BrowserTextModel? browser,
}) {
  final bool inBrowser = browser != null;
  final bool local = settings.kind == PlaygroundSourceKind.local;
  if (local
      ? !localAvailable()
      : !settings.namesServer(modelNeeded: !inBrowser)) {
    return AnswerGap.server;
  }
  final String model = settings.answeringModel(browser: inBrowser);
  if (local && !inBrowser && model.isEmpty) return AnswerGap.model;
  if (forAgent && !modelCallsTools(model)) return AnswerGap.tools;
  if (local && inBrowser && !browser.loaded) return AnswerGap.model;
  return null;
}
