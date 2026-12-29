import 'package:anthology/app_attributes.dart';
import 'package:material_ui/material_ui.dart';

import 'package:omni_accelerant/Pages/group_header.dart';
import 'package:omni_accelerant/l10n/app_localizations.dart';
import 'package:omni_accelerant/l10n/shared_words.dart';

/// The live camera page's route, as the page table spells it.
const String streamRoute = '/stream';

/// The photo page's route: off the rail, under the camera's entry.
const String imageDetectionRoute = '/imageDetection';

/// The route of ObservANT's settings: off the rail, under the camera's entry.
const String cameraSettingsRoute = '/cameraSettings';

/// What the camera pages offer, in the order their switch shows it.
enum CameraMode with PageMode {
  live(Icons.videocam_outlined, streamRoute, <String>['stream']),
  photo(Icons.image_search, imageDetectionRoute, <String>['images', 'bilder']),
  settings(Icons.tune, cameraSettingsRoute, <String>[]);

  const CameraMode(this.icon, this.route, this.keywords);

  @override
  final IconData icon;

  @override
  final String route;

  @override
  final List<String> keywords;

  @override
  String label(AppLocalizations l10n) => switch (this) {
    live => l10n.cameraModeLive,
    photo => l10n.shared.cameraModePhoto,
    settings => l10n.cameraModeSettings,
  };
}

/// The camera pages' heading and the switch between them.
class CameraPageHeader extends StatelessWidget {
  const CameraPageHeader({
    super.key,
    required this.mode,
    required this.appAttributes,
  });

  /// The page this header stands on.
  final CameraMode mode;

  final AppAttributes appAttributes;

  @override
  Widget build(BuildContext context) {
    // The routes alone decide: a question to a camera or to ObservANT would hold up the live page's start.
    final List<String> served = appAttributes.screenConfigurations
        .getAllValidRoutes();
    return GroupHeader<CameraMode>(
      switchKey: const ValueKey<String>('cameraMode'),
      title: AppLocalizations.of(context)!.shared.cameraNav,
      offered: <CameraMode>[
        for (final CameraMode one in CameraMode.values)
          if (served.contains(one.route)) one,
      ],
      mode: mode,
    );
  }
}
