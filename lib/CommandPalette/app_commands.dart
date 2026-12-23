import 'package:anthology/Pages/blog_dependent_screen_configurations.dart';
import 'package:anthology/Pages/stateful_branch_info_provider.dart';
import 'package:anthology/Widgets/CommandPalette/command_palette.dart';
import 'package:anthology/Widgets/CommandPalette/shared_commands.dart';
import 'package:anthology/app_attributes.dart';
import 'package:anthology/app_attributes_scope.dart';
import 'package:flutter/foundation.dart' show defaultTargetPlatform, kIsWeb;
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import 'package:omni_accelerant/Pages/AiPlaygroundPage/ai_page_frame.dart';
import 'package:omni_accelerant/Pages/AiPlaygroundPage/ai_playground_page.dart'
    show agentTabOffered;
import 'package:omni_accelerant/app_pages.dart';
import 'package:omni_accelerant/l10n/app_localizations.dart';

/// What the app's command palette offers: the target's own pages and AI modes, then what every family app has.
List<PaletteCommand> appCommands(BuildContext context, GoRouter router) {
  final AppAttributes? attributes = AppAttributesScope.maybeOf(context);
  if (attributes == null) return const <PaletteCommand>[];
  final AppLocalizations l10n = AppLocalizations.of(context)!;
  final screens = attributes.screenConfigurations;
  final List<AppPage> rail = screens
      .getNavRailPagesConfig()
      .whereType<AppPage>()
      .toList();
  // Only routes this target serves: the board has no AI pages, and speech runs on Linux alone.
  final Set<String> routes = <String>{
    for (final StatefulBranchInfoProvider page in screens.getAllPagesConfigs())
      page.getRoutingName(),
  };
  final String? docsUrl = attributes.appSettings.docsUrl;
  final bool agent = agentTabOffered(
    web: kIsWeb,
    platform: defaultTargetPlatform,
    // Android's bridge is asked by the AI page itself; its switch offers the agent there.
    localText: () => false,
  );
  final PaletteSwitches? switches = paletteSwitches(attributes);
  return <PaletteCommand>[
    for (final AppPage page in rail)
      pageCommand(router, page.label(l10n), page.icon, page.route),
    for (final AiMode mode in AiMode.values)
      if (routes.contains(mode.route) && (mode != AiMode.agent || agent))
        PaletteCommand(
          title: mode.label(l10n),
          icon: mode.icon,
          detail: l10n.aiPlaygroundTitle,
          keywords: const <String>['ai', 'ki'],
          run: () {
            if (mode.route == aiPlaygroundRoute) {
              aiAgentShown.value = mode == AiMode.agent;
            }
            router.go(mode.route);
          },
        ),
    if (docsUrl != null) docsCommand(context, docsUrl),
    if (screens is BlogDependentScreenConfigurations)
      ...blogCommands(context, router, screens.getBlogPagesConfig()),
    ...footerCommands(context, router, screens.getFooterPagesConfig()),
    if (switches != null) ...appearanceCommands(context, switches),
    ...profileCommands(
      context,
      attributes.userSettings.socialMediaLinksConfig ?? const {},
    ),
  ];
}
