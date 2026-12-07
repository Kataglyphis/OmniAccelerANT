import 'package:flutter/foundation.dart';

/// The kinds of build whose pages differ (TP-W9.1): a page is on the rail and routed only where it can run.
enum AppTarget {
  /// Windows and Linux: the Rust core, its webcam and the USB-serial ESP32.
  desktop,

  /// The browser build: ORT Web, the browser's camera and ObservANT over HTTP.
  web,

  /// Android, with neither a serial port nor ObservANT's API; iOS and macOS, which this app does not build,
  /// get the same narrowest set.
  mobile,
}

/// The target a build of [platform] is; [web] wins over the platform the browser runs on.
AppTarget appTargetFor({required bool web, required TargetPlatform platform}) =>
    web
    ? AppTarget.web
    : switch (platform) {
        TargetPlatform.linux || TargetPlatform.windows => AppTarget.desktop,
        _ => AppTarget.mobile,
      };

/// This build's target.
AppTarget get currentAppTarget =>
    appTargetFor(web: kIsWeb, platform: defaultTargetPlatform);
