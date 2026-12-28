import 'package:flutter/foundation.dart';

import 'package:omni_accelerant/src/boot/host_marker.dart'
    if (dart.library.js_interop) 'package:omni_accelerant/src/boot/host_marker_web.dart';

/// The kinds of build whose pages differ (TP-W9.1): a page is on the rail and routed only where it can run.
enum AppTarget {
  /// Windows and Linux: the Rust core, its webcam and the USB-serial ESP32.
  desktop,

  /// The browser build: ORT Web, the browser's camera and ObservANT over HTTP.
  web,

  /// The browser build on the public site, a static host with no ObservANT behind it: the live page is the visitor's
  /// own camera, and ObservANT's settings have no page.
  hosted,

  /// The browser build as ObservANT serves it from the board (TP-W8.7): plain HTTP and no ORT Web or model mirror,
  /// so neither the photo page nor the assistant; its own camera and settings over the same origin.
  board,

  /// Android, with neither a serial port nor ObservANT's API; iOS and macOS, which this app does not build,
  /// get the same narrowest set.
  mobile,
}

/// The rail page the public site opens on when the address names none; only that site's build sets it.
const String hostedStartRoute = String.fromEnvironment('OMNI_START_ROUTE');

/// The target a build of [platform] is; [web] wins over the platform the browser runs on, and [board], then [hosted],
/// over [web].
AppTarget appTargetFor({
  required bool web,
  required TargetPlatform platform,
  bool board = false,
  bool hosted = false,
}) => web
    ? (board
          ? AppTarget.board
          : hosted
          ? AppTarget.hosted
          : AppTarget.web)
    : switch (platform) {
        TargetPlatform.linux || TargetPlatform.windows => AppTarget.desktop,
        _ => AppTarget.mobile,
      };

/// This build's target.
AppTarget get currentAppTarget => appTargetFor(
  web: kIsWeb,
  platform: defaultTargetPlatform,
  board: servedByObservant,
  hosted: hostedStartRoute.isNotEmpty,
);
