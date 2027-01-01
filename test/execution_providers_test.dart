// The device probe, the picker that offers only what loads, and the chip that names what runs.
import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:omni_accelerant/src/inference/execution_providers.dart';
import 'package:omni_accelerant/src/rust/api/onnx.dart';

/// A Windows host whose CUDA has no driver; DirectML and the CPU load.
const List<InferenceDevice> _windows = <InferenceDevice>[
  InferenceDevice(name: 'cpu', kind: 'cpu', loads: true),
  InferenceDevice(
    name: 'cuda',
    kind: 'gpu',
    loads: false,
    reason: 'no CUDA driver',
  ),
  InferenceDevice(
    name: 'directml',
    kind: 'gpu',
    adapter: 'GeForce RTX 2080',
    loads: true,
  ),
];

/// Counts the probes; [gate] holds one until completed.
class _Probe {
  int devices = 0;
  int text = 0;
  Completer<void>? gate;
  Object? fail;

  ExecutionProviders providers() => ExecutionProviders(
    devices: () async {
      devices++;
      await gate?.future;
      if (fail case final Object error) throw error;
      return _windows;
    },
    textProviders: () async {
      text++;
      return const <String>['cpu', 'dml'];
    },
  );
}

Future<List<String>> _picked(
  WidgetTester tester,
  ExecutionProviders providers, {
  String value = autoDevice,
  bool probeOnShow = false,
  bool text = false,
}) async {
  final List<String> picked = <String>[];
  String current = value;
  await tester.pumpWidget(
    MaterialApp(
      home: Scaffold(
        body: StatefulBuilder(
          builder: (context, setState) => ExecutionProviderPicker(
            providers: providers,
            offered: text ? (p) => p.textProviders : (p) => p.detectorDevices,
            value: current,
            label: 'Device',
            probeTooltip: 'Find devices',
            autoLabel: 'Automatic',
            probeOnShow: probeOnShow,
            onChanged: (name) => setState(() {
              picked.add(name);
              current = name;
            }),
          ),
        ),
      ),
    ),
  );
  return picked;
}

List<String> _items(WidgetTester tester) => <String>[
  for (final item
      in tester
              .widget<DropdownButton<String>>(
                find.byKey(const ValueKey<String>('epPicker')),
              )
              .items ??
          const <DropdownMenuItem<String>>[])
    item.value!,
];

void main() {
  test(
    'the probe runs once, offers auto and what loads, and keeps the refusals',
    () async {
      final probe = _Probe();
      final providers = probe.providers();
      expect(providers.probed, isFalse);
      expect(providers.detectorDevices, isNull);
      await Future.wait(<Future<void>>[providers.probe(), providers.probe()]);
      await providers.probe();
      expect((probe.devices, probe.text), (1, 1));
      expect(providers.detectorDevices, <String>['auto', 'cpu', 'directml']);
      expect(providers.textProviders, <String>['cpu', 'dml']);
      expect(providers.refused.map((d) => (d.name, d.reason)), [
        ('cuda', 'no CUDA driver'),
      ]);
    },
  );

  test('a failed probe offers nothing new and tries again', () async {
    final probe = _Probe()..fail = StateError('bridge gone');
    final providers = probe.providers();
    await providers.probe();
    expect(providers.probed, isFalse);
    expect(providers.error, isA<StateError>());
    probe.fail = null;
    await providers.probe();
    expect((probe.devices, providers.probed, providers.error), (2, true, null));
  });

  test('labels name each device and GenAI provider for people', () {
    expect(
      <String>[
        for (final name in <String>[
          'cpu',
          'cuda',
          'directml',
          'dml',
          'migraphx',
          'xnnpack',
          'dnnl',
          'tensorrt',
        ])
          executionProviderLabel(name),
      ],
      <String>[
        'CPU',
        'CUDA',
        'DirectML',
        'DirectML',
        'MIGraphX',
        'XNNPACK',
        'oneDNN',
        'tensorrt',
      ],
    );
  });

  test('a device is named by its kind, its card and its provider', () {
    expect(executionProviderLabel('cuda:1'), 'CUDA 1');
    expect(deviceLabel('cpu', kind: 'cpu'), 'CPU');
    expect(deviceLabel('xnnpack', kind: 'cpu'), 'CPU (XNNPACK)');
    expect(deviceLabel('cuda', kind: 'gpu'), 'GPU (CUDA)');
    expect(
      deviceLabel('directml:1', kind: 'gpu', adapter: ' Radeon RX 9070 XT '),
      'GPU · Radeon RX 9070 XT (DirectML 1)',
    );
    expect(deviceLabel('qnn', kind: 'npu'), 'NPU (QNN)');
    expect(deviceLabel('spacemit', kind: 'npu'), 'NPU (SpacemiT)');
    expect(deviceLabel('future'), 'future');
  });

  testWidgets(
    'the picker probes only on a click, then offers what loads and names what does not',
    (tester) async {
      final probe = _Probe()..gate = Completer<void>();
      final providers = probe.providers();
      final picked = await _picked(tester, providers);
      expect(probe.devices, 0, reason: 'showing the picker never probes');
      expect(_items(tester), <String>['auto']);
      expect(find.text('Automatic'), findsOneWidget);

      await tester.tap(find.byKey(const ValueKey<String>('epProbe')));
      await tester.pump();
      expect(find.byType(CircularProgressIndicator), findsOneWidget);
      probe.gate!.complete();
      await tester.pumpAndSettle();
      expect(_items(tester), <String>['auto', 'cpu', 'directml']);
      expect(find.byKey(const ValueKey<String>('epProbe')), findsNothing);
      expect(
        find.byTooltip('GPU (CUDA): no CUDA driver'),
        findsOneWidget,
        reason: 'a refused device is named with its reason, not offered',
      );

      await tester.tap(find.text('Automatic'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('GPU · GeForce RTX 2080 (DirectML)').last);
      await tester.pumpAndSettle();
      expect(picked, <String>['directml']);
    },
  );

  testWidgets('a saved provider that cannot load gives way to one that does', (
    tester,
  ) async {
    final probe = _Probe();
    final providers = probe.providers();
    final picked = await _picked(
      tester,
      providers,
      value: 'cuda',
      probeOnShow: true,
      text: true,
    );
    expect(probe.text, 1, reason: 'the AI form probes once it shows');
    await tester.pumpAndSettle();
    expect(_items(tester), <String>['cpu', 'dml']);
    expect(picked, <String>['cpu']);
    expect(find.text('CPU'), findsOneWidget);
  });

  testWidgets('a disabled picker keeps its device while a session runs', (
    tester,
  ) async {
    final providers = _Probe().providers();
    await providers.probe();
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: ExecutionProviderPicker(
            providers: providers,
            offered: (p) => p.detectorDevices,
            value: 'directml',
            label: 'Device',
            probeTooltip: 'Find devices',
            autoLabel: 'Automatic',
            enabled: false,
            onChanged: (_) => fail('a running session cannot change device'),
          ),
        ),
      ),
    );
    final DropdownButton<String> dropdown = tester.widget(
      find.byKey(const ValueKey<String>('epPicker')),
    );
    expect(dropdown.value, 'directml');
    expect(dropdown.onChanged, isNull);
  });

  testWidgets('the chip shows the engine under the key tests read', (
    tester,
  ) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(body: ExecutionProviderChip(engine: 'ort on directml')),
      ),
    );
    expect(
      tester
          .widget<Text>(find.byKey(const ValueKey<String>('inferenceProvider')))
          .data,
      'ort on directml',
    );
    expect(find.byIcon(Icons.memory), findsOneWidget);
  });
}
