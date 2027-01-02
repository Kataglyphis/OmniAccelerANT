import 'dart:ffi' show Abi;
import 'dart:io' show Platform;

import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:omni_accelerant/Pages/StreamPage/rust_webcam_view.dart';
import 'package:omni_accelerant/l10n/app_localizations.dart';
import 'package:omni_accelerant/src/profiling/profiling_recorder.dart';
import 'package:omni_accelerant/src/profiling/profiling_stats.dart';
import 'package:omni_accelerant/src/rust/api/webcam.dart';
import 'package:kataglyphis_native_inference/kataglyphis_native_inference.dart';

import 'support/rust_lib.dart';

/// A test-pattern frame travels Rust -> knt_push_frame -> the native texture; the push path needs no camera.
void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  setUpAll(() async {
    await initRustLibOnce();
  });

  testWidgets('a test-pattern frame reaches the native texture', (
    WidgetTester tester,
  ) async {
    // Every desktop build has the webcam engine, and the listing must work without a camera.
    expect(webcamInferenceAvailable(), isTrue);
    await listCameras();

    await tester.pumpWidget(
      const MaterialApp(
        // The view's labels come from AppLocalizations; English keeps the 'Start' finder below.
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        locale: Locale('en'),
        home: Scaffold(
          body: SingleChildScrollView(
            child: Center(child: RustWebcamView(width: 320, height: 240)),
          ),
        ),
      ),
    );
    await _pumpUntil(tester, () => find.byType(Texture).evaluate().isNotEmpty);
    await tester.tap(find.text('Test pattern'));
    await tester.pump();

    // What the profiling page records: the core's probes and the view's own hook.
    final ProfilingRecorder recorder = ProfilingRecorder.instance..start();
    addTearDown(recorder.stop);
    final Finder start = find.text('Start');
    await tester.ensureVisible(start);
    await tester.tap(start);
    await tester.pump();

    const MethodChannel channel = NativeInferenceChannel.channel;
    bool pushed = false;
    final DateTime deadline = DateTime.now().add(const Duration(seconds: 60));
    while (!pushed && DateTime.now().isBefore(deadline)) {
      await tester.pump(const Duration(milliseconds: 250));
      await Future<void>.delayed(const Duration(milliseconds: 250));
      pushed = await channel.invokeMethod<bool>('hasPushedFrame') ?? false;
    }
    expect(
      pushed,
      isTrue,
      reason: 'no frame reached the texture through knt_push_frame in 60 s',
    );
    // The core's own event, not a fake: `auto` is DirectML, else the CPU, on Windows and the CPU on Linux.
    final Finder provider = find.byKey(
      const ValueKey<String>('inferenceProvider'),
    );
    await _pumpUntil(
      tester,
      () => provider.evaluate().isNotEmpty,
      what: 'a detection event',
    );
    final String? engine = tester.widget<Text>(provider).data;
    expect(
      engine,
      Platform.isWindows
          ? anyOf(startsWith('ort on directml'), startsWith('ort on cpu'))
          : startsWith('ort on cpu'),
    );
    // The chip names the model after the engine.
    expect(engine, contains(' · '));
    recorder.stop();
    // Windows arm64 loads a core built for release, which has no probes.
    if (Abi.current() != Abi.windowsArm64) {
      expect(
        CameraPipeline.of(recorder.spans)?.parts.keys,
        CameraPart.values.where((part) => part != CameraPart.readBack),
        reason:
            'no frame was timed on its whole way from the camera to the app',
      );
    }

    final Finder stop = find.text('Stop');
    await tester.ensureVisible(stop);
    await tester.tap(stop);
    await tester.pump();
  }, skip: !(Platform.isLinux || Platform.isWindows));
}

/// Pumps until [done] holds; a texture id arrives over a platform channel, so pumpAndSettle cannot wait for it.
Future<void> _pumpUntil(
  WidgetTester tester,
  bool Function() done, {
  String what = 'the texture',
}) async {
  final DateTime deadline = DateTime.now().add(const Duration(seconds: 30));
  while (!done()) {
    if (DateTime.now().isAfter(deadline)) {
      fail('timed out waiting for $what');
    }
    await tester.pump(const Duration(milliseconds: 100));
    await Future<void>.delayed(const Duration(milliseconds: 100));
  }
}
