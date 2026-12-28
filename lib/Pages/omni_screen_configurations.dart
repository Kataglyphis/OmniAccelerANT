import 'package:anthology/Pages/ErrorPage/error_page_stateful_branch_info_provider.dart';
import 'package:anthology/Pages/Footer/default_footer_pages.dart';
import 'package:anthology/Pages/Footer/footer_page_config.dart';
import 'package:anthology/Pages/stateful_branch_info_provider.dart';
import 'package:anthology/Routing/screen_configurations.dart';
import 'package:omni_accelerant/app_pages.dart';
import 'package:omni_accelerant/app_target.dart';

/// The pages of one target: what its rail shows, and every address its router serves.
class OmniScreenConfigurations extends ScreenConfigurations {
  OmniScreenConfigurations({required this.target});

  /// The build's target; its rail and routes hold only the pages that run there.
  final AppTarget target;

  @override
  List<AppPage> getNavRailPagesConfig() => pagesFor(target);

  /// The pages off the rail, each under the entry it marks.
  List<AppPage> getSubPagesConfig() => subPagesFor(target);

  @override
  List<StatefulBranchInfoProvider> getErrorPagesConfig() {
    return [ErrorPageStatefulBranchInfoProvider()];
  }

  @override
  List<FooterPageConfig> getFooterPagesConfig() => defaultFooterPageConfigs();

  /// The router sends an address that is missing here to the error page, even where it has a page for it.
  @override
  List<StatefulBranchInfoProvider> getAllPagesConfigs() =>
      <StatefulBranchInfoProvider>[
        ...getNavRailPagesConfig(),
        ...getSubPagesConfig(),
        ...getFooterPagesConfig(),
        ...getErrorPagesConfig(),
      ];
}
