import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:omni_accelerant/Pages/StreamPage/wait_sign.dart';

void main() {
  testWidgets('the ring stops, and then the page draws nothing more', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(const MaterialApp(home: WaitSign()));
    await tester.pump(const Duration(seconds: 19));
    expect(find.byType(CircularProgressIndicator), findsOneWidget);
    expect(tester.binding.hasScheduledFrame, isTrue);
    await tester.pump(const Duration(seconds: 2));
    expect(find.byType(CircularProgressIndicator), findsNothing);
    expect(find.byIcon(Icons.hourglass_empty), findsOneWidget);
    await tester.pump();
    expect(tester.binding.hasScheduledFrame, isFalse);
  });
}
