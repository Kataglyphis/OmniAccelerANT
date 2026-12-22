import 'dart:async';

import 'package:flutter_test/flutter_test.dart';

import 'package:omni_accelerant/src/camera/local_camera.dart';

void main() {
  test(
    'each getUserMedia DOMException name maps to the refusal the page names',
    () {
      expect(refusalFor('NotAllowedError'), CameraRefusal.denied);
      expect(refusalFor('PermissionDeniedError'), CameraRefusal.denied);
      expect(refusalFor('SecurityError'), CameraRefusal.denied);
      expect(refusalFor('NotFoundError'), CameraRefusal.noCamera);
      expect(refusalFor('DevicesNotFoundError'), CameraRefusal.noCamera);
      expect(refusalFor('NotReadableError'), CameraRefusal.inUse);
      expect(refusalFor('TrackStartError'), CameraRefusal.inUse);
      expect(refusalFor('AbortError'), CameraRefusal.inUse);
      expect(refusalFor('OverconstrainedError'), CameraRefusal.overconstrained);
      expect(
        refusalFor('ConstraintNotSatisfiedError'),
        CameraRefusal.overconstrained,
      );
      expect(refusalFor('TypeError'), CameraRefusal.other);
      expect(refusalFor(null), CameraRefusal.other);
    },
  );

  test('a camera without a label is counted, as the browser hides labels until the first grant', () {
    expect(const CameraDevice(id: 'a', label: '', index: 1).name, 'Camera 2');
    expect(
      const CameraDevice(id: 'a', label: 'USB Cam', index: 0).name,
      'USB Cam',
    );
  });

  test('the frame rate is 0 until two frames came, then counts the frames in its window', () {
    final FrameRate rate = FrameRate(window: 4);
    expect(rate.fps, 0);
    rate.add(Duration.zero);
    expect(rate.fps, 0);
    rate.add(const Duration(milliseconds: 100));
    expect(rate.fps, closeTo(10, 1e-9));
    for (final int ms in <int>[200, 300, 350, 400]) {
      rate.add(Duration(milliseconds: ms));
    }
    // Only the last four frames count: 200, 300, 350, 400 ms is three gaps in 200 ms.
    expect(rate.fps, closeTo(15, 1e-9));
    rate.add(const Duration(milliseconds: 400));
    rate.add(const Duration(milliseconds: 400));
    rate.add(const Duration(milliseconds: 400));
    expect(
      rate.fps,
      0,
      reason: 'frames with no time between them give no rate, not infinity',
    );
    rate.reset();
    expect(rate.fps, 0);
  });

  test(
    'a later open or close stops the stream an earlier request still brings',
    () async {
      final List<String> stopped = <String>[];
      final HeldStream<String> held = HeldStream<String>(stopped.add);
      final Completer<String> first = Completer<String>();
      final Future<String?> overtaken = held.open(() => first.future);
      expect(await held.open(() async => 'second'), 'second');
      first.complete('first');
      expect(await overtaken, isNull);
      expect(stopped, <String>['first']);
      expect(held.stream, 'second');

      final Completer<String> third = Completer<String>();
      final Future<String?> closedOver = held.open(() => third.future);
      held.close();
      third.complete('third');
      expect(await closedOver, isNull);
      expect(stopped, <String>['first', 'second', 'third']);
      expect(held.stream, isNull);
    },
  );

  test(
    'the native build has no browser camera and refuses to open one',
    () async {
      final LocalCamera camera = createLocalCamera();
      expect(camera.unavailable, CameraRefusal.unsupported);
      expect(await camera.list(), isEmpty);
      await expectLater(
        camera.open(null),
        throwsA(
          isA<CameraRefused>().having(
            (e) => e.reason,
            'reason',
            CameraRefusal.unsupported,
          ),
        ),
      );
      expect(await camera.grab(), isNull);
    },
    // The web build has the browser camera, which local_camera_web_test.dart covers.
    testOn: 'vm',
  );
}
