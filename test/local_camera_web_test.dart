@TestOn('browser')
library;

import 'package:flutter_test/flutter_test.dart';

import 'package:omni_accelerant/src/camera/local_camera.dart';

// check-web-camera.sh sets it and starts Chrome with a fake camera; without it no camera may open.
const bool _fakeCamera = bool.fromEnvironment('OMNI_FAKE_CAMERA');

void main() {
  test('a page on localhost is a secure context, so only the visitor or the device can refuse', () {
    expect(createLocalCamera().unavailable, isNull);
  });

  test(
    'without a camera or a grant, open names its refusal instead of hanging',
    () async {
      final LocalCamera camera = createLocalCamera();
      final Object? error = await camera
          .open(null)
          .then<Object?>((_) => null, onError: (Object e) => e);
      expect(error, isA<CameraRefused>());
      expect(
        (error! as CameraRefused).reason,
        anyOf(CameraRefusal.denied, CameraRefusal.noCamera),
        reason: '$error',
      );
      expect(await camera.grab(), isNull);
    },
    skip: _fakeCamera ? 'the fake camera grants every request' : false,
  );

  test(
    'the fake camera is listed, opens, gives frames and closes',
    () async {
      final LocalCamera camera = createLocalCamera();
      expect(camera.viewType, isNotEmpty);
      final CameraSize size = (await camera.open(null))!;
      expect(size.width, greaterThan(0));
      expect(size.height, greaterThan(0));
      final List<CameraDevice> cameras = await camera.list();
      expect(cameras, isNotEmpty);
      expect(cameras.first.name, isNotEmpty);
      CameraFrame? frame;
      for (int i = 0; i < 50 && frame == null; i++) {
        frame = await camera.grab();
        if (frame == null) {
          await Future<void>.delayed(const Duration(milliseconds: 50));
        }
      }
      expect(
        frame,
        isNotNull,
        reason: 'no frame in 2.5 s from the fake camera',
      );
      final CameraSize again = (await camera.open(cameras.first.id))!;
      expect(
        again.width,
        size.width,
        reason: 'reopening by id gives the same camera',
      );
      await camera.close();
      expect(
        await camera.grab(),
        isNull,
        reason: 'a closed camera gives no frame',
      );
    },
    skip: _fakeCamera ? false : 'needs check-web-camera.sh and its fake camera',
  );

  test(
    'a close or a second open while the camera opens stops the first stream',
    () async {
      final LocalCamera camera = createLocalCamera();
      final Future<CameraSize?> closedOver = camera.open(null);
      await camera.close();
      expect(await closedOver, isNull);
      expect(await camera.grab(), isNull, reason: 'the camera stayed on');

      final Future<CameraSize?> overtaken = camera.open(null);
      final Future<CameraSize?> latest = camera.open(null);
      expect(await overtaken, isNull);
      expect(await latest, isNotNull);
      await camera.close();
    },
    skip: _fakeCamera ? false : 'needs check-web-camera.sh and its fake camera',
  );
}
