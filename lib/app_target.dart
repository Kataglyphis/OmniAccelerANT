import 'package:flutter/foundation.dart';

import 'package:omni_accelerant/src/boot/host_marker.dart'
    if (dart.library.js_interop) 'package:omni_accelerant/src/boot/host_marker_web.dart';

/// The kinds of build whose pages differ (TP-W9.1): a page is on the rail and routed only where it can run.
enum AppTarget {
  /// Windows and Linux: the Rust core, its webcam and the USB-serial ESP32.
  desktop,

  /// The browser build: ORT Web, the browser's camera and ObservANT over HTTP.
  web,

  /// The browser build as ObservANT serves it from the board (TP-W8.7): plain HTTP and no ORT Web or model mirror,
  /// so neither the Images nor the AI page; its own camera and settings over the same origin.
  board,

  /// Android, with neither a serial port nor ObservANT's API; iOS and macOS, which this app does not build,
  /// get the same narrowest set.
  mobile,
}

/// The target a build of [platform] is; [web] wins over the platform the browser runs on, and [board] over [web].
AppTarget appTargetFor({
  required bool web,
  required TargetPlatform platform,
  bool board = false,
}) => web
    ? (board ? AppTarget.board : AppTarget.web)
    : switch (platform) {
        TargetPlatform.linux || TargetPlatform.windows => AppTarget.desktop,
        _ => AppTarget.mobile,
      };

/// This build's target.
AppTarget get currentAppTarget => appTargetFor(
  web: kIsWeb,
  platform: defaultTargetPlatform,
  board: servedByObservant,
);
