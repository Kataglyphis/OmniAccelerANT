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
import 'package:omni_accelerant/Pages/group_header.dart';
import 'package:omni_accelerant/app_pages.dart';
import 'package:omni_accelerant/app_target.dart';
import 'package:omni_accelerant/l10n/app_localizations.dart';

/// What the app's command palette offers: the target's own pages, one by one for a group, then what every family app has.
List<PaletteCommand> appCommands(BuildContext context, GoRouter router) {
  final AppAttributes? attributes = AppAttributesScope.maybeOf(context);
  if (attributes == null) return const <PaletteCommand>[];
  final AppLocalizations l10n = AppLocalizations.of(context)!;
  final screens = attributes.screenConfigurations;
  // Only routes this target serves: the board has no assistant, and dictation runs on Linux alone.
  final List<String> routes = screens.getAllValidRoutes();
  final String? docsUrl = attributes.appSettings.docsUrl;
  final bool agent = agentTabOffered(
    web: kIsWeb,
    platform: defaultTargetPlatform,
    // Android's bridge is asked by the assistant's page itself; its switch offers the agent there.
    localText: () => false,
  );
  final bool files = filesModeAvailableFor(currentAppTarget);
  final PaletteSwitches? switches = paletteSwitches(attributes);
  return <PaletteCommand>[
    for (final AppPage page
        in screens.getNavRailPagesConfig().whereType<AppPage>())
      ..._pageCommands(router, l10n, page, <PageMode>[
        for (final PageMode mode in page.modes)
          if (routes.contains(mode.route) &&
              (mode != AiMode.agent || agent) &&
              (mode != AiMode.files || files))
            mode,
      ]),
    if (docsUrl != null) docsCommand(context, docsUrl),
    ...footerCommands(context, router, screens.getFooterPagesConfig()),
    if (switches != null) ...appearanceCommands(context, switches),
    ...profileCommands(
      context,
      attributes.userSettings.socialMediaLinksConfig ?? const {},
    ),
  ];
}

/// One command per mode in [offered], named after the group; a [page] with only one is named after the group alone.
List<PaletteCommand> _pageCommands(
  GoRouter router,
  AppLocalizations l10n,
  AppPage page,
  List<PageMode> offered,
) {
  final String group = page.label(l10n);
  if (offered.isEmpty) {
    return <PaletteCommand>[pageCommand(router, group, page.icon, page.route)];
  }
  final bool alone = offered.length == 1;
  final Set<String> named = <String>{};
  return <PaletteCommand>[
    for (final PageMode mode in offered)
      PaletteCommand(
        title: alone ? group : '$group: ${mode.label(l10n)}',
        icon: alone ? page.icon : mode.icon,
        // The agent and the files share the chat's address, and no address may stand twice, so they name none.
        detail: named.add(mode.route) ? mode.route : null,
        keywords: <String>[if (alone) mode.label(l10n), ...mode.keywords],
        run: () {
          mode.choose();
          router.go(mode.route);
        },
      ),
  ];
}
