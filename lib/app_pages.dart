import 'package:anthology/Pages/Footer/footer.dart';
import 'package:anthology/Pages/LandingPage/landing_page.dart';
import 'package:anthology/Pages/navbar_page_config.dart';
import 'package:anthology/app_attributes.dart';
import 'package:material_ui/material_ui.dart';
import 'package:omni_accelerant/Pages/AboutMePage/about_me_page.dart';
import 'package:omni_accelerant/Pages/AiPlaygroundPage/ai_playground_page.dart';
import 'package:omni_accelerant/Pages/CameraSettingsPage/camera_settings_page.dart';
import 'package:omni_accelerant/Pages/DevicePage/device_page.dart';
import 'package:omni_accelerant/Pages/ProfilingPage/profiling_page.dart';
import 'package:omni_accelerant/Pages/StreamPage/hosted_stream_page.dart';
import 'package:omni_accelerant/Pages/StreamPage/stream_page.dart';
import 'package:omni_accelerant/app_target.dart';
import 'package:omni_accelerant/blog_dependent_app_attributes.dart';
import 'package:omni_accelerant/l10n/app_localizations.dart';
import 'package:omni_accelerant/src/profiling/profiling_recorder.dart';

/// Builds one navigation page from the shared footer and the app's attributes.
typedef AppPageBuilder = Widget Function(
  Footer footer,
  AppAttributes appAttributes,
  OmniBlogDependentAppAttributes blogDependentAppAttributes,
);

/// One navigation-rail page: its route, rail entry and widget.
class AppPage extends NavBarPageConfig {
  AppPage({
    required this.route,
    required this.icon,
    required this.selectedIcon,
    required this.label,
    required this.build,
    this.runsOn,
  });

  final String route;
  final IconData icon;
  final IconData selectedIcon;
  final String Function(AppLocalizations l10n) label;
  final AppPageBuilder build;

  /// The targets the page can run on; `null` is every target.
  final Set<AppTarget>? runsOn;

  bool runsOnTarget(AppTarget target) => runsOn?.contains(target) ?? true;

  @override
  NavigationDestination getNavigationDestination(BuildContext context) {
    return NavigationDestination(
      tooltip: '',
      icon: Icon(icon),
      label: label(AppLocalizations.of(context)!),
      selectedIcon: Icon(selectedIcon),
    );
  }

  @override
  String getRoutingName() => route;
}

/// [appPages] that run on [target], in rail order: what its rail shows and its router serves.
List<AppPage> pagesFor(AppTarget target) => <AppPage>[
  for (final AppPage page in appPages)
    if (page.runsOnTarget(target)) page,
];

/// The navigation-rail pages in rail order; routing, the layout test and the web check read this table. A `runsOn`
/// line keeps a page off the targets it cannot run on; `app-page-routes.sh` reads it too.
final List<AppPage> appPages = <AppPage>[
  AppPage(
    route: '/stream',
    icon: Icons.camera_enhance_outlined,
    selectedIcon: Icons.camera_enhance,
    label: (l10n) => l10n.stream,
    runsOn: {
      AppTarget.desktop,
      AppTarget.web,
      AppTarget.board,
      AppTarget.mobile,
    },
    build: (footer, app, blog) => StreamPage(
      footer: footer,
      appAttributes: app,
      webrtcSettings: blog.webrtcSettings,
    ),
  ),
  // The same address on the public site, where no ObservANT streams: the visitor's own camera.
  AppPage(
    route: '/stream',
    icon: Icons.camera_enhance_outlined,
    selectedIcon: Icons.camera_enhance,
    label: (l10n) => l10n.cameraSettingsNav,
    runsOn: {AppTarget.hosted},
    build: (footer, app, blog) =>
        HostedStreamPage(footer: footer, appAttributes: app),
  ),
  AppPage(
    route: '/cameraSettings',
    icon: Icons.tune_outlined,
    selectedIcon: Icons.tune,
    label: (l10n) => l10n.cameraSettingsNav,
    // ObservANT's settings over HTTP: only the web build has the API, natively it answers nothing.
    runsOn: {AppTarget.web, AppTarget.board},
    build: (footer, app, blog) =>
        CameraSettingsPage(footer: footer, appAttributes: app),
  ),
  AppPage(
    route: '/device',
    icon: Icons.usb_outlined,
    selectedIcon: Icons.usb,
    label: (l10n) => l10n.deviceNav,
    // TP-W8.5: Web Serial in the browser; Android has no serial port, the board's plain-HTTP page no Web Serial.
    runsOn: {AppTarget.desktop, AppTarget.web, AppTarget.hosted},
    build: (footer, app, blog) =>
        DevicePage(footer: footer, appAttributes: app),
  ),
  AppPage(
    route: '/aiPlayground',
    icon: Icons.smart_toy_outlined,
    selectedIcon: Icons.smart_toy,
    label: (l10n) => l10n.aiPlaygroundNav,
    // The board's page has no ORT Web, model mirror or HTTPS, so no local model (TP-W8.7).
    runsOn: {
      AppTarget.desktop,
      AppTarget.web,
      AppTarget.hosted,
      AppTarget.mobile,
    },
    build: (footer, app, blog) =>
        AiPlaygroundPage(footer: footer, appAttributes: app),
  ),
  // Debug and profile builds only; release tree-shakes the page and everything only it uses.
  if (profilingAvailable)
    AppPage(
      route: '/profiling',
      icon: Icons.speed_outlined,
      selectedIcon: Icons.speed,
      label: (l10n) => l10n.profilingNav,
      // The board's page has no detector of its own to time.
      runsOn: {
        AppTarget.desktop,
        AppTarget.web,
        AppTarget.hosted,
        AppTarget.mobile,
      },
      build: (footer, app, blog) =>
          ProfilingPage(footer: footer, appAttributes: app),
    ),
  AppPage(
    route: '/landingPage',
    icon: Icons.house_outlined,
    selectedIcon: Icons.house,
    label: (l10n) => l10n.homepage,
    build: (footer, app, blog) => LandingPage(
      footer: footer,
      appAttributes: app,
      blogDependentAppAttributes: blog,
    ),
  ),
  AppPage(
    route: '/aboutMe',
    icon: Icons.person_outlined,
    selectedIcon: Icons.person,
    label: (l10n) => l10n.aboutme,
    build: (footer, app, blog) => AboutMePage(
      footer: footer,
      appAttributes: app,
      check: blog.updateCheck,
    ),
  ),
];
