// Each state of the search by meaning and of the scanned pages fits, reads and is named for a screen reader, in each width, theme and language.
@TestOn('vm')
library;

import 'package:flutter_test/flutter_test.dart';
import 'package:omni_accelerant/src/rust/frb_generated.dart';

import 'support/fake_models.dart';
import 'support/files_layout.dart';
import 'support/files_page.dart';
import 'support/meaning_states.dart';
import 'support/scan_states.dart';

void main() {
  final FakeModels core = FakeModels();
  setUpAll(() => RustLib.initMock(api: core));

  for (final MapEntry(key: name, value: state) in meaningStates.entries) {
    checkLayout(
      name,
      (WidgetTester tester) => meaningPage(tester, core, state),
      happens: (FilesPage page) async => state.happens?.call(page, core),
    );
  }
  for (final MapEntry(key: name, value: state) in scanStates.entries) {
    checkLayout(
      name,
      (WidgetTester tester) => scanPage(tester, core, state),
      happens: (FilesPage page) async => state.happens?.call(page, core),
    );
  }
}
