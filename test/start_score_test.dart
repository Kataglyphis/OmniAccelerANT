import 'package:flutter_test/flutter_test.dart';
import 'package:omni_accelerant/src/camera_view/detection_settings.dart';
import 'package:omni_accelerant/src/inference/start_score.dart';
import 'package:omni_accelerant/src/rust/frb_generated.dart';

import 'support/fake_detector_labels.dart';

void main() {
  test(
    'a web app built by hand and open without the core leaves no box out',
    () {
      expect(startScore(), 0);
      expect(DetectionSettings().scoreThreshold, 0);
    },
  );

  group('with the Rust core', () {
    setUpAll(() => RustLib.initMock(api: FakeDetectorLabelsApi()));
    tearDownAll(RustLib.dispose);

    test('the web build\'s number wins, and without one the core is asked', () {
      expect(startScore('0.35'), 0.35);
      expect(startScore(''), fakeStartScore);
      expect(
        startScore(),
        fakeStartScore,
        reason: 'no test run names a number',
      );
    });

    test('a camera starts there until its threshold is chosen', () {
      final settings = DetectionSettings();
      expect(settings.scoreThreshold, fakeStartScore);
      settings.remember(classes: <int>[15]);
      expect(settings.scoreThreshold, fakeStartScore);
      settings.remember(scoreThreshold: 0.6);
      expect(settings.scoreThreshold, 0.6);
      expect(DetectionSettings(scoreThreshold: 0.5).scoreThreshold, 0.5);
    });
  });
}
