// The APK's detector is named to the core before anything detects on Android, and never elsewhere.
@TestOn('vm')
library;

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kataglyphis_native_inference/kataglyphis_native_inference.dart';
import 'package:omni_accelerant/src/inference/apk_detector.dart';

void main() {
  test('the path the plugin answers goes to the core, twice as well', () async {
    final List<String> named = <String>[];
    Future<String?> name() => nameApkDetector(
      modelPath: () async => '/files/models/detector.onnx',
      useModel: named.add,
    );
    expect(await name(), '/files/models/detector.onnx');
    expect(await name(), '/files/models/detector.onnx');
    expect(named, hasLength(2));
  });

  test('an APK without a detector names nothing', () async {
    expect(
      await nameApkDetector(
        modelPath: () async => null,
        useModel: (_) => fail('no model to name'),
      ),
      isNull,
    );
  });

  testWidgets(
    'only Android asks the plugin, and no detector there is an error',
    (WidgetTester tester) async {
      final List<String> calls = <String>[];
      tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
        NativeInferenceChannel.channel,
        (MethodCall call) async {
          calls.add(call.method);
          return null;
        },
      );
      addTearDown(
        () => tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
          NativeInferenceChannel.channel,
          null,
        ),
      );
      if (defaultTargetPlatform == TargetPlatform.android) {
        await expectLater(requireApkDetector(), throwsA(isA<NoApkDetector>()));
        expect(calls, <String>['detectorModel']);
      } else {
        await requireApkDetector();
        expect(calls, isEmpty);
      }
    },
    variant: const TargetPlatformVariant(<TargetPlatform>{
      TargetPlatform.android,
      TargetPlatform.linux,
      TargetPlatform.windows,
    }),
  );
}
