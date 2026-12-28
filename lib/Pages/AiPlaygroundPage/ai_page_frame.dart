import 'package:anthology/Layout/ResponsiveDesign/single_page.dart';
import 'package:anthology/Pages/Footer/footer.dart';
import 'package:anthology/app_attributes.dart';
import 'package:anthology/app_attributes_scope.dart';
import 'package:flutter/foundation.dart'
    show TargetPlatform, defaultTargetPlatform;
import 'package:material_ui/material_ui.dart';

import 'package:omni_accelerant/Pages/group_header.dart';
import 'package:omni_accelerant/app_target.dart';
import 'package:omni_accelerant/l10n/app_localizations.dart';

/// The route of the chat and the agent, as the page table spells it.
const String aiPlaygroundRoute = '/aiPlayground';

/// The dictation page's route: off the rail, under the assistant's entry.
const String speechToTextRoute = '/speechToText';

/// Whether [target] on [platform] runs speech to text. Linux comes first; Windows, the browser and Android follow once each is verified.
bool speechToTextAvailableFor(AppTarget target, TargetPlatform platform) =>
    target == AppTarget.desktop && platform == TargetPlatform.linux;

/// Whether this build runs the dictation page; elsewhere it has neither a route nor a place in the switch.
bool speechToTextAvailable() =>
    speechToTextAvailableFor(currentAppTarget, defaultTargetPlatform);

/// What the assistant's pages offer, in the order their switch shows it.
enum AiMode with PageMode {
  chat(Icons.chat_bubble_outline, aiPlaygroundRoute, _assistantKeywords),
  agent(Icons.smart_toy_outlined, aiPlaygroundRoute, _assistantKeywords),
  speech(Icons.mic_none, speechToTextRoute, <String>[
    'ai',
    'ki',
    'speech',
    'sprache',
  ]);

  const AiMode(this.icon, this.route, this.keywords);

  /// What the page was called on the rail and in its heading.
  static const List<String> _assistantKeywords = <String>[
    'ai',
    'ki',
    'playground',
    'ki-spielwiese',
  ];

  @override
  final IconData icon;

  @override
  final String route;

  @override
  final List<String> keywords;

  @override
  String label(AppLocalizations l10n) => switch (this) {
    chat => l10n.aiModeChat,
    agent => l10n.aiModeAgent,
    speech => l10n.aiModeDictation,
  };

  /// Dictation leaves the choice alone, so the assistant opens again as it was left.
  @override
  void choose() {
    if (route == aiPlaygroundRoute) aiAgentShown.value = this == agent;
  }
}

/// Whether the assistant's page shows the agent instead of the chat, kept while the visitor moves between the pages.
final ValueNotifier<bool> aiAgentShown = ValueNotifier<bool>(false);

/// The assistant pages' heading and the switch between them.
class AiPageHeader extends StatelessWidget {
  const AiPageHeader({super.key, required this.mode, this.agent = true});

  /// The page this header stands on.
  final AiMode mode;

  /// False where this build runs no agent loop.
  final bool agent;

  @override
  Widget build(BuildContext context) {
    final List<String>? served = AppAttributesScope.maybeOf(context)
        ?.screenConfigurations
        .getAllValidRoutes();
    // Without the app around it, as in a widget test, the build's own target decides.
    final bool speech =
        served?.contains(speechToTextRoute) ?? speechToTextAvailable();
    return GroupHeader<AiMode>(
      switchKey: const ValueKey<String>('aiMode'),
      title: AppLocalizations.of(context)!.assistantNav,
      offered: <AiMode>[
        AiMode.chat,
        if (agent) AiMode.agent,
        if (speech) AiMode.speech,
      ],
      mode: mode,
    );
  }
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

/// How tall the main card of the pages in an [AiPageFrame] is: the window without the bars and the heading, within what stays usable.
double aiStageHeight(BuildContext context) =>
    (MediaQuery.sizeOf(context).height - 300).clamp(420, 760);

/// The card a conversation or an agent's run fills; it scrolls inside while the page scrolls around it.
class ConversationCard extends StatelessWidget {
  const ConversationCard({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) => SizedBox(
    height: aiStageHeight(context),
    child: Card(child: child),
  );
}
