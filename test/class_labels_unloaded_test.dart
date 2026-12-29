import 'package:anthology/Widgets/Detection/class_names.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:omni_accelerant/Pages/CameraSettingsPage/class_labels.dart';

void main() {
  test(
    'without the Rust core the list is absent, and a name is still translated',
    () {
      expect(detectorClassNames(), isEmpty);
      expect(className('cat', 'de'), 'Katze');
      expect(watchedLabel(<String>['cat'], 'de'), 'Katze');
    },
  );
}
