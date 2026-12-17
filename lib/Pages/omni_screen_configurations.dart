import 'package:omni_accelerant/app_pages.dart';
import 'package:omni_accelerant/Pages/DataPage/BlockOverviewPage/block_overview_page_config.dart';
import 'package:anthology/Pages/ErrorPage/error_page_stateful_branch_info_provider.dart';
import 'package:anthology/Pages/blog_dependent_screen_configurations.dart';
import 'package:anthology/blog_page_config.dart';
import 'package:anthology/Pages/Footer/default_footer_pages.dart';
import 'package:anthology/Pages/Footer/footer_page_config.dart';
import 'package:anthology/my_two_cents_config.dart';
import 'package:anthology/Pages/simple_page_config.dart';
import 'package:anthology/Pages/stateful_branch_info_provider.dart';
import 'package:omni_accelerant/Pages/ImageDetectionPage/image_detection_page.dart';
import 'package:omni_accelerant/Pages/SpeechToTextPage/speech_to_text_page.dart';
import 'package:flutter/foundation.dart' show defaultTargetPlatform;
import 'package:omni_accelerant/app_target.dart';
import 'package:anthology/Routing/screen_configurations.dart';

class OmniScreenConfigurations extends ScreenConfigurations
    with BlogDependentScreenConfigurations {
  List<BlogPageConfig> blogPageConfigs;
  OmniScreenConfigurations({
    required this.blogPageConfigs,
    required this.target,
  });

  /// The build's target; its rail and routes hold only the pages that run there.
  final AppTarget target;

  @override
  List<AppPage> getNavRailPagesConfig() => pagesFor(target);

  @override
  List<StatefulBranchInfoProvider> getErrorPagesConfig() {
    return [ErrorPageStatefulBranchInfoProvider()];
  }

  @override
  List<FooterPageConfig> getFooterPagesConfig() => defaultFooterPageConfigs();

  // from here on everything is blog dependend
  @override
  List<BlogPageConfig> getBlogPagesConfig() {
    return blogPageConfigs;
  }

  // No media reviews here; the shared mixin asks every site for its list.
  @override
  List<MyTwoCentsConfig> getMediaCriticsPagesConfig() =>
      const <MyTwoCentsConfig>[];

  @override
  List<StatefulBranchInfoProvider> getDataPagesConfig() {
    // The Images page is off the rail, so it is routed with the data pages.
    return [
      BlockOverviewPageConfig(),
      if (imageDetectionTargets.contains(target))
        const SimplePageConfig(imageDetectionRoute),
      if (speechToTextAvailableFor(target, defaultTargetPlatform))
        const SimplePageConfig(speechToTextRoute),
    ];
  }
}
