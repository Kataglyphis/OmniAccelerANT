import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';
import 'package:go_router/go_router.dart';
import 'package:anthology/Pages/Footer/default_footer_pages.dart';
import 'package:omni_accelerant/Pages/WebLicensesPage/web_licenses_page.dart';
import 'package:omni_accelerant/app_pages.dart';
import 'package:omni_accelerant/app_target.dart';
import 'package:anthology/Pages/DataPage/BlockOverviewPage/block_overview_page.dart';
import 'package:omni_accelerant/blog_dependent_app_attributes.dart';
import 'package:anthology/Routing/router_creater.dart';
import 'package:anthology/app_attributes.dart';
import 'package:anthology/Pages/stateful_branch_info_provider.dart';
import 'package:anthology/Widgets/Motion/page_entrance.dart';
import 'package:omni_accelerant/Pages/ImageDetectionPage/image_detection_page.dart';
import 'package:omni_accelerant/Pages/ImageDetectionPage/native_image_detection_page.dart';
import 'package:omni_accelerant/Pages/SpeechToTextPage/speech_to_text_page.dart';
import 'package:omni_accelerant/src/boot/url_options.dart';

/// All OmniAccelerANT routes, each paired with its [StatefulBranchInfoProvider]; the footer, blog and error pages come from ANThology's helpers.
class OmniRoutes extends RoutesCreator {
  OmniBlogDependentAppAttributes blogDependentAppAttributes;

  /// Whether the licences route lists the web build's inventory instead of the native registry.
  final bool webLicenses;

  OmniRoutes({
    required this.blogDependentAppAttributes,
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
      startPageIndex(hostedStartRoute, currentPageIndex, _railPages),
    );
  }

  @override
  List<(Widget, StatefulBranchInfoProvider)> getAllPagesWithConfigs(
    AppAttributes appAttributes,
  ) {
    final screens =
        blogDependentAppAttributes.blogDependentScreenConfigurations;
    final data = screens.getDataPagesConfig();
    final List<(Widget, StatefulBranchInfoProvider)> pages = [
      ..._getNavBarPagesAndConfigs(appAttributes),
      ...footerPagesWithConfigs(appAttributes),
      ...blogPagesWithConfigs(appAttributes, screens.getBlogPagesConfig()),
      ...pairPagesWithConfigs([
        BlockOverviewPage(
          footer: getFooter(appAttributes),
          appAttributes: appAttributes,
          blogDependentAppAttributes: blogDependentAppAttributes,
        ),
        // Only where the target runs it; its config is then in the list as well.
        if (data.any((c) => c.getRoutingName() == imageDetectionRoute))
          if (kIsWeb)
            ImageDetectionPage(
              footer: getFooter(appAttributes),
              appAttributes: appAttributes,
            )
          else
            NativeImageDetectionPage(
              footer: getFooter(appAttributes),
              appAttributes: appAttributes,
            ),
        if (data.any((c) => c.getRoutingName() == speechToTextRoute))
          SpeechToTextPage(
            footer: getFooter(appAttributes),
            appAttributes: appAttributes,
          ),
      ], data),
      ...errorPagesWithConfigs(appAttributes),
    ];
    return <(Widget, StatefulBranchInfoProvider)>[
      for (final (Widget page, StatefulBranchInfoProvider config) in pages)
        (PageEntrance(child: page), config),
    ];
  }

  /// The rail's pages for the build's target, as the screen configurations hold them.
  List<AppPage> get _railPages => blogDependentAppAttributes
      .blogDependentScreenConfigurations
      .getNavRailPagesConfig()
      .cast<AppPage>();

  List<(Widget, StatefulBranchInfoProvider)> _getNavBarPagesAndConfigs(
    AppAttributes appAttributes,
  ) {
    final pages = _railPages;
    return pairPagesWithConfigs([
      for (final page in pages)
        page.build(
          getFooter(appAttributes),
          appAttributes,
          blogDependentAppAttributes,
        ),
    ], pages);
  }
}
