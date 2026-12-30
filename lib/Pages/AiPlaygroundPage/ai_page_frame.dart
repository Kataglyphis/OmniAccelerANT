import 'dart:math' show max;

import 'package:anthology/Widgets/mode_header.dart' show pageStageHeight;
import 'package:anthology/Layout/ResponsiveDesign/single_page.dart';
import 'package:anthology/Pages/Footer/footer.dart';
import 'package:anthology/app_attributes.dart';
import 'package:flutter/foundation.dart'
    show TargetPlatform, defaultTargetPlatform;
import 'package:material_ui/material_ui.dart';

import 'package:omni_accelerant/Pages/group_header.dart';
import 'package:omni_accelerant/app_target.dart';
import 'package:omni_accelerant/l10n/app_localizations.dart';
import 'package:omni_accelerant/l10n/shared_words.dart';

/// The route of the chat, the agent and the files, as the page table spells it.
const String aiPlaygroundRoute = '/aiPlayground';

/// Whether the text field has a microphone for [target] on [platform]. Linux comes first; Windows, the browser and Android follow once each is verified.
bool speechToTextAvailableFor(AppTarget target, TargetPlatform platform) =>
    target == AppTarget.desktop && platform == TargetPlatform.linux;

/// Whether this build writes down what somebody says.
bool speechToTextAvailable() =>
    speechToTextAvailableFor(currentAppTarget, defaultTargetPlatform);

/// Whether [target] keeps an index of the user's files: the core does on Windows and Linux only.
bool filesModeAvailableFor(AppTarget target) => target == AppTarget.desktop;

/// What the assistant's pages offer, in the order their switch shows it.
enum AiMode with PageMode {
  chat(Icons.chat_bubble_outline, aiPlaygroundRoute, _assistantKeywords),
  agent(Icons.smart_toy_outlined, aiPlaygroundRoute, _assistantKeywords),
  files(Icons.folder_outlined, aiPlaygroundRoute, <String>[
    'ai',
    'ki',
    'files',
    'documents',
    'dateien',
    'dokumente',
    'fichiers',
  ]);

  const AiMode(this.icon, this.route, this._keywords);

  /// What the page was called on the rail and in its heading.
  static const List<String> _assistantKeywords = <String>[
    'ai',
    'ki',
    'playground',
    'ki-spielwiese',
  ];

  /// Dictation was a page of its own once; now its microphone stands in the chat's text field.
  static const List<String> _speechKeywords = <String>[
    'speech',
    'dictation',
    'sprache',
    'diktat',
    'dictée',
  ];

  @override
  final IconData icon;

  @override
  final String route;

  final List<String> _keywords;

  @override
  List<String> get keywords => <String>[
    ..._keywords,
    if (this == chat && speechToTextAvailable()) ..._speechKeywords,
  ];

  @override
  String label(AppLocalizations l10n) => switch (this) {
    chat => l10n.aiModeChat,
    agent => l10n.aiModeAgent,
    files => l10n.aiModeFiles,
  };

  @override
  void choose() => aiModeShown.value = this;
}

/// What the assistant's page shows, kept while the visitor moves between the pages.
final ValueNotifier<AiMode> aiModeShown = ValueNotifier<AiMode>(AiMode.chat);

/// The assistant pages' heading and the switch between them.
class AiPageHeader extends StatelessWidget {
  const AiPageHeader({
    super.key,
    required this.mode,
    this.agent = true,
    this.files = true,
  });

  /// The page this header stands on.
  final AiMode mode;

  /// False where this build runs no agent loop.
  final bool agent;

  /// False where this build keeps no index of files.
  final bool files;

  @override
  Widget build(BuildContext context) => GroupHeader<AiMode>(
    switchKey: const ValueKey<String>('aiMode'),
    title: AppLocalizations.of(context)!.shared.assistantNav,
    offered: <AiMode>[
      AiMode.chat,
      if (agent) AiMode.agent,
      if (files) AiMode.files,
    ],
    mode: mode,
  );
}

/// The frame of the assistant's and most camera pages: [children] in one readable column between the app bar and the footer.
class AiPageFrame extends StatelessWidget {
  const AiPageFrame({
    super.key,
    required this.appAttributes,
    required this.footer,
    required this.children,
  });

  final AppAttributes appAttributes;
  final Footer footer;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) => SinglePage(
    footer: footer,
    appAttributes: appAttributes,
    showMediumSizeLayout: appAttributes.showMediumSizeLayout,
    showLargeSizeLayout: appAttributes.showLargeSizeLayout,
    children: <Widget>[
      Padding(
        padding: const EdgeInsets.all(16),
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: groupColumnWidth),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              spacing: 12,
              children: children,
            ),
          ),
        ),
      ),
    ],
  );
}

/// The card a conversation or an agent's run fills; it scrolls inside while the page scrolls around it.
class ConversationCard extends StatelessWidget {
  const ConversationCard({super.key, this.above = 0, required this.child});

  /// The height of what stands above the card for a while; the card gives it up, so its text field stays in view.
  final double above;
  final Widget child;

  static const double _least = 320;

  @override
  Widget build(BuildContext context) => SizedBox(
    height: max(_least, pageStageHeight(context) - above),
    child: Card(child: child),
  );
}
