import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';
import 'package:go_router/go_router.dart';
import 'package:anthology/Pages/ErrorPage/error_page_stateful_branch_info_provider.dart';
import 'package:anthology/Pages/Footer/default_footer_pages.dart';
import 'package:omni_accelerant/Pages/WebLicensesPage/web_licenses_page.dart';
import 'package:omni_accelerant/Pages/omni_screen_configurations.dart';
import 'package:omni_accelerant/app_pages.dart';
import 'package:omni_accelerant/app_target.dart';
import 'package:anthology/Routing/router_creater.dart';
import 'package:anthology/app_attributes.dart';
import 'package:anthology/Pages/stateful_branch_info_provider.dart';
import 'package:anthology/Widgets/Motion/page_entrance.dart';
import 'package:omni_accelerant/settings/webrtc_settings.dart';
import 'package:omni_accelerant/src/boot/url_options.dart';
import 'package:omni_accelerant/src/updates/update_check.dart';

/// Where the addresses of former pages lead; links to them still arrive here. The blog stands on jonasheinle.de alone, and
/// dictation is the microphone in the assistant's text field.
const Map<String, String> formerRoutes = <String, String>{
  '/landingPage': '/aboutMe',
  '/aiBlog': '/aboutMe',
  '/aiBlog2': '/aboutMe',
  '/rendering': '/aboutMe',
  '/blockEntries': '/aboutMe',
  '/speechToText': '/aiPlayground',
};

/// All OmniAccelerANT routes, each paired with its [StatefulBranchInfoProvider]; the footer and error pages come from ANThology's helpers.
class OmniRoutes extends RoutesCreator {
  /// What the live camera page starts its stream with.
  final WebRTCSettings webrtcSettings;

  /// What *About me* asks for a newer release.
  final UpdateCheck updateCheck;

  /// Whether the licences route lists the web build's inventory instead of the native registry.
  final bool webLicenses;

  OmniRoutes({
    required this.webrtcSettings,
    required this.updateCheck,
    this.webLicenses = kIsWeb,
  });

  /// On the web the licences route shows what `/app/` ships; the registry's native entries do not apply there.
  @override
  List<(Widget, StatefulBranchInfoProvider)> footerPagesWithConfigs(
    AppAttributes appAttributes,
  ) {
    final pages = super.footerPagesWithConfigs(appAttributes);
    if (!webLicenses) {
      return pages;
    }
    return [
      for (final (page, config) in pages)
        config.getRoutingName() == openSourceLicensesRoute
            ? (
                WebLicensesPage(
                  footer: getFooter(appAttributes),
                  appAttributes: appAttributes,
                ),
                config,
              )
            : (page, config),
    ];
  }

  /// Opens on [hostedStartRoute] when the build names one, as the public site's does.
  @override
  GoRouter getRouterConfig(
    AppAttributes appAttributes,
    AnimationController controller,
    void Function(int value) handleChangedPageIndex,
    int currentPageIndex,
  ) {
    return super.getRouterConfig(
      appAttributes,
      controller,
      handleChangedPageIndex,
      startPageIndex(
        hostedStartRoute,
        currentPageIndex,
        _screens(appAttributes).getNavRailPagesConfig(),
      ),
    );
  }

  /// The shared router sends an unknown address to the error page with its path in `from`; a former one goes on from
  /// there.
  @override
  GoRoute buildGoRouteForSPA(
    (Widget, StatefulBranchInfoProvider) allPagesWithConfigs,
    AppAttributes appAttributes,
  ) {
    final GoRoute route = super.buildGoRouteForSPA(
      allPagesWithConfigs,
      appAttributes,
    );
    if (allPagesWithConfigs.$2 is! ErrorPageStatefulBranchInfoProvider) {
      return route;
    }
    final List<String> served = appAttributes.screenConfigurations
        .getAllValidRoutes();
    return GoRoute(
      path: route.path,
      pageBuilder: route.pageBuilder,
      redirect: (_, GoRouterState state) {
        final String? now = formerRoutes[state.uri.queryParameters['from']];
        // A board has no assistant.
        return served.contains(now) ? now : null;
      },
    );
  }

  @override
  List<(Widget, StatefulBranchInfoProvider)> getAllPagesWithConfigs(
    AppAttributes appAttributes,
  ) {
    final OmniScreenConfigurations screens = _screens(appAttributes);
    final AppPageServices services = (
      webrtcSettings: webrtcSettings,
      updateCheck: updateCheck,
    );
    final List<(Widget, StatefulBranchInfoProvider)> pages = [
      // The rail's first: the shell takes a page's place in this list for its place on the rail.
      for (final AppPage page in <AppPage>[
        ...screens.getNavRailPagesConfig(),
        ...screens.getSubPagesConfig(),
      ])
        (page.build(getFooter(appAttributes), appAttributes, services), page),
      ...footerPagesWithConfigs(appAttributes),
      ...errorPagesWithConfigs(appAttributes),
    ];
    return <(Widget, StatefulBranchInfoProvider)>[
      for (final (Widget page, StatefulBranchInfoProvider config) in pages)
        (PageEntrance(child: page), config),
    ];
  }

  /// The pages of the build's target.
  OmniScreenConfigurations _screens(AppAttributes appAttributes) =>
      appAttributes.screenConfigurations as OmniScreenConfigurations;
}
