import 'package:omni_accelerant/l10n/app_localizations.dart';

/// What the app knows of the language models it offers, by the start of their names in OxidANT's `llm.lock` and on the
/// site, in the order it offers them: the best answers first, though they take longer.
enum LanguageModel {
  largerQwen('qwen3_5_2b', 'Qwen3.5-2B', callsTools: true),
  qwen('qwen3_0_6b', 'Qwen3-0.6B', callsTools: true),
  smolLm('smollm2_135m_instruct', 'SmolLM2-135M', callsTools: false);

  const LanguageModel(this.prefix, this.label, {required this.callsTools});

  final String prefix;

  /// The name people read.
  final String label;

  /// Whether the agent can work with it.
  final bool callsTools;

  static LanguageModel? of(String name) =>
      values.where((model) => name.startsWith(model.prefix)).firstOrNull;
}

/// The downloads of `llm.lock` in bytes, by their SHA-256: a page that shows a size asks no server for it.
const Map<String, int> modelArchiveBytes = <String, int>{
  '3ac33417031e5fdd629f71d24d6ac1e75abb6fe9716191c7b680062bb2027d69': 320407584,
  '74cd3ee7aa3c5293c613a8edeff2bb29476b27037e25de3d520acc5014129dc4': 526058748,
  '43925543e6bff4cc0990ab2ab63fbf1c0e24cb087e6ab4b36efeb92cb5cad666':
      1004297288,
  'b3853a1cd5c0af0d604fdae0b3d495a2f3d4ec7ab0653704b4e6b896d5a27f8f': 70149824,
  'ea4d8b6816a7326d4f2147fc1f89edec2f548de9ddbfd41e21ff1534e87cc81a': 88879712,
};

/// [models] in the order of [LanguageModel], and one the app does not know last.
List<T> offeredModels<T>(Iterable<T> models, String Function(T model) name) =>
    <T>[
      for (final LanguageModel? known in <LanguageModel?>[
        ...LanguageModel.values,
        null,
      ])
        ...models.where((T model) => LanguageModel.of(name(model)) == known),
    ];

/// [text] as the last question to [model]. Qwen3 thinks before it answers, which took half a minute and most of the
/// answer's tokens. Its own switch turns that off: in front it held for 12 of 12 questions, behind them for 11.
String questionFor(String model, String text) =>
    LanguageModel.of(model) == LanguageModel.qwen ? '/no_think $text' : text;

/// Whether the model [name] is the one to take of [offered]: the first the app knows, in the order of [LanguageModel].
bool modelRecommended(String name, Iterable<String> offered) =>
    LanguageModel.of(name) != null &&
    LanguageModel.of(name) ==
        LanguageModel.of(offeredModels(offered, (String one) => one).first);

/// How people read the model [name]; one the app does not know keeps its name.
String modelLabel(String name) => LanguageModel.of(name)?.label ?? name;

/// Whether the agent can work with the model [name]; one the app does not know is left to try.
bool modelCallsTools(String name) => LanguageModel.of(name)?.callsTools ?? true;

/// What the model [name] is good for, in one line; one the app does not know has none.
String? modelNote(String name, AppLocalizations l10n) =>
    switch (LanguageModel.of(name)) {
      LanguageModel.smolLm => l10n.aiModelSmolLm,
      LanguageModel.qwen => l10n.aiModelQwen,
      LanguageModel.largerQwen => l10n.aiModelLargerQwen,
      null => null,
    };
