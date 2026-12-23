import 'dart:ui' show FramePhase, FrameTiming;

import 'package:flutter_test/flutter_test.dart';
import 'package:omni_accelerant/src/profiling/profiling_recorder.dart';

/// Runs on the VM and, in the web lane, in Chrome: each has a clock of its own.
void main() {
  final TestWidgetsFlutterBinding binding =
      LiveTestWidgetsFlutterBinding.ensureInitialized();

  test('the recorder counts microseconds', () async {
    final ProfilingRecorder recorder = ProfilingRecorder();
    final int startUs = recorder.now();
    await Future<void>.delayed(const Duration(milliseconds: 60));
    expect(recorder.now() - startUs, inInclusiveRange(55000, 5000000));
  });

  testWidgets('and on the clock that stamps the engine\'s frames', (
    WidgetTester tester,
  ) async {
    final ProfilingRecorder recorder = ProfilingRecorder();
    final int beforeUs = recorder.now();
    final List<int> builds = <int>[];
    void keep(List<FrameTiming> frames) => builds.addAll(
      frames
          .map((f) => f.timestampInMicroseconds(FramePhase.buildStart))
          .where((int us) => us >= beforeUs),
    );
    binding.addTimingsCallback(keep);
    addTearDown(() => binding.removeTimingsCallback(keep));
    // The engine reports its frames in batches.
    for (var i = 0; i < 60 && builds.isEmpty; i++) {
      await tester.pump(const Duration(milliseconds: 50));
    }
    expect(builds, isNotEmpty, reason: 'no frame was built after the start');
    expect(builds.first, lessThan(recorder.now()));
  });
}
