// ObservANT's device menu on the camera's settings page: what it lists, what a choice posts, and a device that does not load.
import 'package:anthology/material_compatibility.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:omni_accelerant/Pages/CameraSettingsPage/camera_settings.dart';
import 'package:omni_accelerant/Pages/CameraSettingsPage/device_chooser.dart';
import 'package:omni_accelerant/l10n/app_localizations.dart';

const String _devices =
    '{"devices":[{"name":"cpu","kind":"cpu","adapter":null,"loads":true,"reason":null},'
    '{"name":"directml","kind":"gpu","adapter":"GeForce RTX 2080","loads":true,"reason":null},'
    '{"name":"cuda","kind":"gpu","adapter":null,"loads":false,"reason":"no driver"}]}';

/// An ObservANT that moves its model when told to; [answer] is what `GET /settings` says of the device.
class _Camera {
  String answer =
      '"device":"auto","device_switching":false,"device_error":null';
  final List<Map<String, Object>> posts = <Map<String, Object>>[];
  int listed = 0;

  Widget page({Future<String?> Function()? devices}) => MaterialApp(
    builder: anthologyMaterialBuilder,
    localizationsDelegates: const [
      AppLocalizations.delegate,
      ...anthologyLocalizationsDelegates,
    ],
    supportedLocales: AppLocalizations.supportedLocales,
    locale: const Locale('en'),
    home: Scaffold(
      body: SingleChildScrollView(
        child: CameraSettingsPanel(
          fetchSettings: () async =>
              '{"name":"Cam","rotate":0,"score":0.25,$answer}',
          saveSettings: (update) async {
            posts.add(update);
            answer =
                '"device":"${update['device']}","device_switching":true,"device_error":null';
            return true;
          },
          fetchHealthz: () async => '{"ok":true,"name":"Cam","inference":true,"backend":"ort","execution_provider":"directml"}',
          fetchDevices:
              devices ??
              () async {
                listed++;
                return _devices;
              },
          preview: (_) => const SizedBox.shrink(),
        ),
      ),
    ),
  );
}

Future<void> _find(WidgetTester tester) async {
  final find_ = find.byKey(const ValueKey('camera-find-devices'));
  await tester.ensureVisible(find_);
  await tester.tap(find_);
  await tester.pump();
  await tester.pump();
}

void main() {
  test('only ObservANT\'s own answer is a device list', () {
    for (final body in <String?>[
      null,
      '[]',
      '{"devices":3}',
      '<!doctype html>',
    ]) {
      expect(ObservantDevice.parseList(body), isNull, reason: body);
    }
    final kept = ObservantDevice.parseList(
      '{"devices":[{"name":"cpu"},{"name":"cpu","loads":true}]}',
    )!;
    expect(kept.single.label, 'CPU');
  });

  testWidgets(
    'the menu lists the cards once asked, and a choice moves the model',
    (tester) async {
      final camera = _Camera();
      await tester.pumpWidget(camera.page());
      await tester.pump();
      expect(find.text('The model runs on'), findsOneWidget);
      expect(find.text('Automatic'), findsOneWidget);
      expect(
        find.textContaining('ort on directml', findRichText: true),
        findsOneWidget,
      );
      expect(camera.listed, 0, reason: 'showing the page starts no GPU driver');

      await _find(tester);
      expect(camera.listed, 1);
      expect(
        find.text('Not usable here: GPU (CUDA). no driver'),
        findsOneWidget,
      );

      final menu = find.byKey(const ValueKey('camera-device'));
      await tester.ensureVisible(menu);
      await tester.tap(menu);
      await tester.pumpAndSettle(const Duration(milliseconds: 50));
      expect(find.text('CPU'), findsWidgets);
      await tester.tap(find.text('GPU · GeForce RTX 2080 (DirectML)').last);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 500));
      expect(camera.posts, <Object>[
        <String, Object>{'device': 'directml'},
      ]);
      expect(find.text('Switching …'), findsOneWidget);
      expect(
        tester.widget<DropdownButton<String>>(menu).onChanged,
        isNull,
        reason: 'one switch at a time',
      );

      // The page asks again while the model moves, and then says how it went.
      camera.answer = '"device":"directml","device_switching":false,"device_error":"no memory left"';
      await tester.pump(const Duration(seconds: 3));
      await tester.pump();
      expect(find.text('Switching …'), findsNothing);
      expect(find.textContaining('no memory left'), findsOneWidget);
      expect(tester.widget<DropdownButton<String>>(menu).value, 'directml');
    },
  );

  testWidgets(
    'a chosen device the list lacks stays named, and no answer says so',
    (tester) async {
      final camera = _Camera()
        ..answer =
            '"device":"cuda:1","device_switching":false,"device_error":"gone"';
      await tester.pumpWidget(camera.page(devices: () async => null));
      await tester.pump();
      expect(find.text('CUDA 1'), findsOneWidget);
      expect(find.textContaining('gone'), findsOneWidget);
      await _find(tester);
      expect(
        find.text('The camera did not answer with its devices'),
        findsOneWidget,
      );
      expect(
        find.byKey(const ValueKey('camera-find-devices')),
        findsOneWidget,
        reason: 'it can be asked again',
      );
    },
  );

  testWidgets('a camera from before the choice shows no menu', (tester) async {
    final camera = _Camera()..answer = '"classes":["cat"]';
    await tester.pumpWidget(camera.page());
    await tester.pump();
    expect(find.byKey(const ValueKey('camera-device')), findsNothing);
  });
}
