@TestOn('browser')
library;

import 'package:flutter_test/flutter_test.dart';
import 'package:omni_accelerant/src/profiling/profiling_recorder.dart';

import 'support/profiling_page_app.dart';

void main() {
  testWidgets(
    'a browser tells neither its refresh rate nor what the core does',
    (WidgetTester tester) async {
      final ProfilingRecorder recorder = ProfilingRecorder(now: () => 0)
        ..start();
      addTearDown(recorder.stop);
      measureAnotherPage(recorder);
      await pumpProfilingPage(tester, recorder: recorder);
      expect(find.text('Budget 16.7 ms, assuming 60 Hz'), findsOneWidget);
      expect(
        find.text(
          'A browser tells neither threads nor load, and no operations.',
        ),
        findsOneWidget,
      );
    },
  );
}
