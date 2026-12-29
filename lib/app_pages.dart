import 'package:anthology/Pages/Footer/footer.dart';
import 'package:anthology/Pages/navbar_page_config.dart';
import 'package:anthology/app_attributes.dart';
import 'package:flutter/foundation.dart' show defaultTargetPlatform, kIsWeb;
import 'package:material_ui/material_ui.dart';
import 'package:omni_accelerant/Pages/AboutMePage/about_me_page.dart';
import 'package:omni_accelerant/Pages/AiPlaygroundPage/ai_page_frame.dart';
import 'package:omni_accelerant/Pages/AiPlaygroundPage/ai_playground_page.dart';
import 'package:omni_accelerant/Pages/CameraSettingsPage/camera_settings_page.dart';
import 'package:omni_accelerant/Pages/DevicePage/device_page.dart';
import 'package:omni_accelerant/Pages/ImageDetectionPage/image_detection_page.dart';
import 'package:omni_accelerant/Pages/ImageDetectionPage/native_image_detection_page.dart';
import 'package:omni_accelerant/Pages/ProfilingPage/profiling_page.dart';
import 'package:omni_accelerant/Pages/SpeechToTextPage/speech_to_text_page.dart';
import 'package:omni_accelerant/Pages/StreamPage/camera_header.dart';
import 'package:omni_accelerant/Pages/StreamPage/hosted_stream_page.dart';
import 'package:omni_accelerant/Pages/StreamPage/stream_page.dart';
import 'package:omni_accelerant/Pages/group_header.dart';
import 'package:omni_accelerant/app_target.dart';
import 'package:omni_accelerant/l10n/app_localizations.dart';
import 'package:omni_accelerant/l10n/shared_words.dart';
import 'package:omni_accelerant/settings/webrtc_settings.dart';
import 'package:omni_accelerant/src/profiling/profiling_recorder.dart';
import 'package:omni_accelerant/src/updates/update_check.dart';

/// What single pages need beside the attributes: the live camera's settings, and the update checker of *About me*.
typedef AppPageServices = ({
  WebRTCSettings webrtcSettings,
  UpdateCheck updateCheck,
});

/// Builds one page from the shared footer, the app's attributes and the [AppPageServices].
typedef AppPageBuilder = Widget Function(
  Footer footer,
  AppAttributes appAttributes,
  AppPageServices services,
);

/// One page: its route, its entry on the rail or the one it belongs to, and its widget.
class AppPage extends NavBarPageConfig {
  AppPage({
    required this.route,
    required this.icon,
    required this.selectedIcon,
    required this.label,
    required this.build,
    this.railRoute,
    this.modes = const <PageMode>[],
    this.runsOn,
    this.runsIf,
  });

  final String route;
  final IconData icon;
  final IconData selectedIcon;
  final String Function(AppLocalizations l10n) label;
  final AppPageBuilder build;

  /// The rail page this one is reached from and marks there; `null` for a page on the rail itself.
  @override
  final String? railRoute;

  /// What the switch on a rail page's group can offer; a mode shows only where its route is served.
  final List<PageMode> modes;

  /// The targets the page can run on; `null` is every target.
  final Set<AppTarget>? runsOn;

  /// What else decides whether a target runs the page. Asked on every call: the table is built once, and its first
  /// platform would stay.
  final bool Function(AppTarget target)? runsIf;

  bool runsOnTarget(AppTarget target) =>
      (runsOn?.contains(target) ?? true) && (runsIf?.call(target) ?? true);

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

/// The rail pages that run on [target], in rail order.
List<AppPage> pagesFor(AppTarget target) => <AppPage>[
  for (final AppPage page in appPages)
    if (page.railRoute == null && page.runsOnTarget(target)) page,
];

/// The pages off the rail that run on [target]; each is reached from its [AppPage.railRoute]'s page.
List<AppPage> subPagesFor(AppTarget target) => <AppPage>[
  for (final AppPage page in appPages)
    if (page.railRoute != null && page.runsOnTarget(target)) page,
];

/// Every page: first the rail's in rail order, then those off the rail. Routing, the layout test and the web check read
/// this table. A `runsOn` line keeps a page off the targets it cannot run on; `app-page-routes.sh` reads it too.
final List<AppPage> appPages = <AppPage>[
  AppPage(
    route: '/stream',
    icon: Icons.camera_enhance_outlined,
    selectedIcon: Icons.camera_enhance,
    label: (l10n) => l10n.shared.cameraNav,
    modes: CameraMode.values,
    runsOn: {
      AppTarget.desktop,
      AppTarget.web,
      AppTarget.board,
      AppTarget.mobile,
    },
    build: (footer, app, services) => StreamPage(
      footer: footer,
      appAttributes: app,
      webrtcSettings: services.webrtcSettings,
    ),
  ),
  // The same address on the public site, where no ObservANT streams: the visitor's own camera.
  AppPage(
    route: '/stream',
    icon: Icons.camera_enhance_outlined,
    selectedIcon: Icons.camera_enhance,
    label: (l10n) => l10n.shared.cameraNav,
    modes: CameraMode.values,
    runsOn: {AppTarget.hosted},
    build: (footer, app, _) =>
        HostedStreamPage(footer: footer, appAttributes: app),
  ),
  AppPage(
    route: '/aiPlayground',
    icon: Icons.smart_toy_outlined,
    selectedIcon: Icons.smart_toy,
    label: (l10n) => l10n.shared.assistantNav,
    modes: AiMode.values,
    // The board's page has no ORT Web, model mirror or HTTPS, so no local model (TP-W8.7).
    runsOn: {
      AppTarget.desktop,
      AppTarget.web,
      AppTarget.hosted,
      AppTarget.mobile,
    },
    build: (footer, app, _) =>
        AiPlaygroundPage(footer: footer, appAttributes: app),
  ),
  AppPage(
    route: '/device',
    icon: Icons.usb_outlined,
    selectedIcon: Icons.usb,
    label: (l10n) => l10n.shared.devicesNav,
    // TP-W8.5: Web Serial in the browser; Android has no serial port, the board's plain-HTTP page no Web Serial.
    runsOn: {AppTarget.desktop, AppTarget.web, AppTarget.hosted},
    build: (footer, app, _) => DevicePage(footer: footer, appAttributes: app),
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
      build: (footer, app, _) =>
          ProfilingPage(footer: footer, appAttributes: app),
    ),
  AppPage(
    route: '/aboutMe',
    icon: Icons.person_outlined,
    selectedIcon: Icons.person,
    label: (l10n) => l10n.shared.aboutme,
    build: (footer, app, services) => AboutMePage(
      footer: footer,
      appAttributes: app,
      check: services.updateCheck,
    ),
  ),
  AppPage(
    route: '/imageDetection',
    railRoute: '/stream',
    icon: CameraMode.photo.icon,
    selectedIcon: CameraMode.photo.icon,
    label: CameraMode.photo.label,
    // ORT Web in the browser, the Rust core and the package's model elsewhere.
    runsOn: {
      AppTarget.desktop,
      AppTarget.web,
      AppTarget.hosted,
      AppTarget.mobile,
    },
    build: (footer, app, _) => kIsWeb
        ? ImageDetectionPage(footer: footer, appAttributes: app)
        : NativeImageDetectionPage(footer: footer, appAttributes: app),
  ),
  AppPage(
    route: '/cameraSettings',
    railRoute: '/stream',
    icon: CameraMode.settings.icon,
    selectedIcon: CameraMode.settings.icon,
    label: CameraMode.settings.label,
    // ObservANT's settings over HTTP: only the web build has the API, natively it answers nothing.
    runsOn: {AppTarget.web, AppTarget.board},
    build: (footer, app, _) =>
        CameraSettingsPage(footer: footer, appAttributes: app),
  ),
  AppPage(
    route: '/speechToText',
    railRoute: '/aiPlayground',
    icon: AiMode.speech.icon,
    selectedIcon: AiMode.speech.icon,
    label: AiMode.speech.label,
    runsOn: {AppTarget.desktop},
    runsIf: (target) => speechToTextAvailableFor(target, defaultTargetPlatform),
    build: (footer, app, _) =>
        SpeechToTextPage(footer: footer, appAttributes: app),
  ),
];
