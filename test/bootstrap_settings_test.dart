// The settings main() reads before the first frame, as shipped; VM only, as a Chrome test serves no app assets to rootBundle.
@TestOn('vm')
library;

import 'package:anthology_test_support/settings_contract.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:omni_accelerant/l10n/app_localizations.dart';
import 'package:omni_accelerant/main.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('the shipped settings load, and every file they name exists', () async {
    final OmniBootstrapData settings = await loadAppSettings();
    await expectSharedSettings(
      settings,
      supportedLocales: AppLocalizations.supportedLocales,
    );
    final (appSettings, _, _, webrtcSettings) = settings;
    expect(appSettings.appTitleEn, 'OmniAccelerANT');
    // Host-relative, so one build serves a board under any address; only web resolves it to wss://<host>.
    expect(webrtcSettings.signalingServerUrl, endsWith('/webrtc-ws'));
    expect(webrtcSettings.texture.width, isPositive);
    expect(webrtcSettings.texture.height, isPositive);
  });
}
