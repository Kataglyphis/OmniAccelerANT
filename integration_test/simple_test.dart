import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:omni_accelerant/main.dart';

import 'support/rust_lib.dart';
import '../test/support/fake_update_check.dart';

/// The app initializes and mounts with the Rust bridge loaded.
void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  setUpAll(() async {
    await initRustLibOnce();
  });

  group('App Initialization', () {
    testWidgets('App widget mounts successfully', (WidgetTester tester) async {
      await tester.pumpWidget(App(updateCheck: fakeUpdateCheck()));
      await tester.pumpAndSettle();

      // Verify the app has loaded by checking for a basic widget
      expect(find.byType(App), findsOneWidget);
    });
  });
}
