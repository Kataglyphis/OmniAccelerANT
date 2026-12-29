import 'package:anthology/Widgets/Detection/class_names.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:omni_accelerant/Pages/CameraSettingsPage/class_labels.dart';
import 'package:omni_accelerant/src/rust/frb_generated.dart';

import 'support/fake_detector_labels.dart';

void main() {
  setUpAll(() => RustLib.initMock(api: FakeDetectorLabelsApi()));

  test('the class names are the core detector_labels, at their ids', () {
    expect(detectorClassNames(), fakeDetectorLabels);
  });

  test('a class the core reports has its German name on a German page', () {
    expect(className('cat', 'de'), 'Katze');
    expect(className('dog', 'de'), 'Hund');
    expect(className('toothbrush', 'de'), 'Zahnbürste');
    expect(className('cat', 'fr'), 'chat');
    expect(className('cat', 'en'), 'cat');
    expect(className('unicorn', 'de'), 'unicorn');
    expect(watchedLabel(<String>['cat', 'dog'], 'de'), 'Katze / Hund');
  });
}
