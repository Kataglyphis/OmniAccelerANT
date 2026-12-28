// A GPU package that was started for another provider says so at once, instead of failing on each page.

import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:omni_accelerant/main.dart';
import 'package:omni_accelerant/src/boot/rust_core.dart';
import 'package:omni_accelerant/src/rust/frb_generated.dart';

import 'support/fake_update_check.dart';

const String _refusal =
    "KATAGLYPHIS_ORT_DEVICE='dnnl' is not in this package; it takes cuda, cpu and auto";

class _Core extends Fake implements RustLibApi {
  int asked = 0;

  @override
  void crateApiOnnxCheckOrtDevice() {
    asked++;
    throw _refusal;
  }
}

void main() {
  final _Core core = _Core();
  setUpAll(() => RustLib.initMock(api: core));
  setUp(() => core.asked = 0);

  testWidgets('a refused device stands in the window, with what it takes', (
    WidgetTester tester,
  ) async {
    await loadRustCore(() async {}, optional: false);
    await tester.pumpWidget(App(updateCheck: fakeUpdateCheck()));
    await tester.pumpAndSettle();
    expect(find.text(_refusal), findsOneWidget);
    expect(find.byType(Router<Object>), findsNothing);
  });

  test('a page without the core asks for no device', () async {
    TestWidgetsFlutterBinding.ensureInitialized();
    await loadRustCore(() async => throw StateError('none'), optional: true);
    // The question comes before the settings, which a browser test has no server for.
    loadBootData().ignore();
    expect(core.asked, 0);
  });
}
