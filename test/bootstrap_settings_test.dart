// The settings main() reads before the first frame, as shipped; VM only, as a Chrome test serves no app assets to rootBundle.
@TestOn('vm')
library;

import 'dart:ui' show Locale;

import 'package:anthology/SocialMedia/Settings/social_media_settings.dart';
import 'package:anthology/kataglyphis_profile.dart';
import 'package:flutter/services.dart' show rootBundle;
import 'package:flutter_test/flutter_test.dart';
import 'package:omni_accelerant/l10n/app_localizations.dart';
import 'package:omni_accelerant/main.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  // ANThology's expectSharedSettings asks for a post, which this app no longer has.
  test('the shipped settings load, and every file they name exists', () async {
    final (appSettings, userSettings, webrtcSettings) = await loadAppSettings();
    expect(appSettings.appTitleEn, 'OmniAccelerANT');
    expect(
      appSettings.supportedLocales,
      unorderedEquals(<String>[
        for (final Locale locale in AppLocalizations.supportedLocales)
          locale.languageCode,
      ]),
      reason: 'a language the app offers must have its texts, and the other way round',
    );
    final List<String> profile = <String?>[
      userSettings.assetPathImgOfMe,
      userSettings.aboutMeFileDe,
      userSettings.aboutMeFileEn,
      userSettings.aboutMeFileFr,
    ].nonNulls.toList();
    expect(profile, everyElement(startsWith('$kataglyphisRoot/')));
    for (final String asset in profile) {
      final file = await rootBundle.load(asset);
      expect(file.lengthInBytes, isPositive, reason: asset);
    }
    // A network without an icon in ANThology renders as an empty footer button.
    expect(socialNetworksWithoutIcon(userSettings), isEmpty);
    // Host-relative, so one build serves a board under any address; only web resolves it to wss://<host>.
    expect(webrtcSettings.signalingServerUrl, endsWith('/webrtc-ws'));
    expect(webrtcSettings.texture.width, isPositive);
    expect(webrtcSettings.texture.height, isPositive);
  });
}
