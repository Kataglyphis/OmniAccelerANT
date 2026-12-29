import 'package:omni_accelerant/l10n/app_localizations.dart';

/// What the app knows of the language models it offers, by the start of their names in OxidANT's `llm.lock` and on the site.
enum LanguageModel {
  smolLm('smollm2_135m_instruct', 'SmolLM2-135M', callsTools: false),
  qwen('qwen3_0_6b', 'Qwen3-0.6B', callsTools: true);

  const LanguageModel(this.prefix, this.label, {required this.callsTools});

  final String prefix;

  /// The name people read.
  final String label;

  /// Whether the agent can work with it.
  final bool callsTools;

  static LanguageModel? of(String name) =>
      values.where((model) => name.startsWith(model.prefix)).firstOrNull;
}

/// How people read the model [name]; one the app does not know keeps its name.
String modelLabel(String name) => LanguageModel.of(name)?.label ?? name;

/// Whether the agent can work with the model [name]; one the app does not know is left to try.
bool modelCallsTools(String name) => LanguageModel.of(name)?.callsTools ?? true;

/// What the model [name] is good for, in one line; one the app does not know has none.
String? modelNote(String name, AppLocalizations l10n) =>
    switch (LanguageModel.of(name)) {
      LanguageModel.smolLm => l10n.aiModelSmolLm,
      LanguageModel.qwen => l10n.aiModelQwen,
      null => null,
    };
