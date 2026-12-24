import 'package:anthology/Layout/ResponsiveDesign/single_page.dart';
import 'package:anthology/Pages/Footer/footer.dart';
import 'package:anthology/app_attributes.dart';
import 'package:flutter/foundation.dart'
    show TargetPlatform, defaultTargetPlatform;
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import 'package:omni_accelerant/app_target.dart';
import 'package:omni_accelerant/l10n/app_localizations.dart';

/// The AI page's route, as the rail's table spells it.
const String aiPlaygroundRoute = '/aiPlayground';

/// The camera page's route, as the rail's table spells it.
const String streamRoute = '/stream';

/// The Images page's route: off the rail, which has no room for a seventh entry on a phone.
const String imageDetectionRoute = '/imageDetection';

/// The targets that run the Images page: ORT Web in the browser, the Rust core and the package's model elsewhere.
const Set<AppTarget> imageDetectionTargets = <AppTarget>{
  AppTarget.web,
  AppTarget.hosted,
  AppTarget.desktop,
  AppTarget.mobile,
};

/// Whether this build runs the Images page; elsewhere it has neither a route nor a place in the switch.
bool imageDetectionAvailable() =>
    imageDetectionTargets.contains(currentAppTarget);

/// The speech page's route: off the rail, as the Images page is.
const String speechToTextRoute = '/speechToText';

/// Whether [target] on [platform] runs speech to text. Linux comes first; Windows, the browser and Android follow once each is verified.
bool speechToTextAvailableFor(AppTarget target, TargetPlatform platform) =>
    target == AppTarget.desktop && platform == TargetPlatform.linux;

/// Whether this build runs the speech page; elsewhere it has neither a route nor a place in the switch.
bool speechToTextAvailable() =>
    speechToTextAvailableFor(currentAppTarget, defaultTargetPlatform);

/// What the AI pages offer, in the order their switch shows it.
enum AiMode {
  chat(Icons.chat_bubble_outline),
  agent(Icons.smart_toy_outlined),
  images(Icons.image_search),
  speech(Icons.mic_none);

  const AiMode(this.icon);

  final IconData icon;

  /// The page the mode is on; chat and agent share one.
  String get route => switch (this) {
    chat || agent => aiPlaygroundRoute,
    images => imageDetectionRoute,
    speech => speechToTextRoute,
  };

  String label(AppLocalizations l10n) => switch (this) {
    chat => l10n.aiModeChat,
    agent => l10n.aiModeAgent,
    images => l10n.aiModeImages,
    speech => l10n.aiModeSpeech,
  };
}

/// Whether the AI page shows the agent instead of the chat, kept while the visitor moves between the AI pages.
final ValueNotifier<bool> aiAgentShown = ValueNotifier<bool>(false);

/// The AI pages' heading and the switch between them: one line on a wide window, two on a phone.
class AiPageHeader extends StatelessWidget {
  const AiPageHeader({super.key, required this.mode, this.agent = true});

  /// The page this header stands on.
  final AiMode mode;

  /// False where this build runs no agent loop.
  final bool agent;

  /// From this window width on the switch has room for icons.
  static const double _iconsFrom = 480;

  void _open(BuildContext context, AiMode next) {
    switch (next) {
      case AiMode.chat || AiMode.agent:
        aiAgentShown.value = next == AiMode.agent;
        // The AI page listens to the value; the other pages have to go there.
        if (mode != AiMode.chat && mode != AiMode.agent) {
          context.go(aiPlaygroundRoute);
        }
      case AiMode.images || AiMode.speech:
        context.go(next.route);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final bool icons = MediaQuery.sizeOf(context).width >= _iconsFrom;
    final List<AiMode> offered = <AiMode>[
      AiMode.chat,
      if (agent) AiMode.agent,
      if (imageDetectionAvailable()) AiMode.images,
      if (speechToTextAvailable()) AiMode.speech,
    ];
    return Wrap(
      alignment: WrapAlignment.spaceBetween,
      crossAxisAlignment: WrapCrossAlignment.center,
      spacing: 16,
      runSpacing: 8,
      children: <Widget>[
        Semantics(
          header: true,
          child: Text(
            l10n.aiPlaygroundTitle,
            style: Theme.of(context).textTheme.headlineSmall,
          ),
        ),
        if (offered.length > 1)
          SegmentedButton<AiMode>(
            key: const ValueKey<String>('aiMode'),
            showSelectedIcon: false,
            segments: <ButtonSegment<AiMode>>[
              for (final AiMode one in offered)
                ButtonSegment<AiMode>(
                  value: one,
                  icon: icons ? Icon(one.icon) : null,
                  label: Text(one.label(l10n)),
                ),
            ],
            selected: <AiMode>{mode},
            onSelectionChanged: (Set<AiMode> next) =>
                _open(context, next.single),
          ),
      ],
    );
  }
}

/// The AI pages' frame: [children] in one readable column between the app bar and the footer.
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
            constraints: const BoxConstraints(maxWidth: 900),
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

/// How tall the AI pages' main card is: the window without the bars and the heading, within what stays usable.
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
