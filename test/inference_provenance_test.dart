import 'package:anthology/material_compatibility.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:omni_accelerant/Pages/ImageDetectionPage/provenance_panel.dart';
import 'package:omni_accelerant/l10n/app_localizations.dart';
import 'package:omni_accelerant/src/inference/inference_backend.dart';

import 'support/loader_provenance.dart';

/// The table of [probe]'s build, and its refusal as a page shows it above the picture.
Future<void> _pumpPanel(
  WidgetTester tester,
  InferenceProbe probe, {
  Locale locale = const Locale('en'),
}) => tester.pumpWidget(
  MaterialApp(
    builder: anthologyMaterialBuilder,
    localizationsDelegates: const [
      AppLocalizations.delegate,
      ...anthologyLocalizationsDelegates,
    ],
    supportedLocales: AppLocalizations.supportedLocales,
    locale: locale,
    home: Scaffold(
      body: SingleChildScrollView(
        child: Builder(
          builder: (context) => Column(
            children: <Widget>[
              if (!probe.ok)
                inferenceRefusal(
                  AppLocalizations.of(context)!,
                  probe,
                  AppLocalizations.of(context)!.inferenceUnavailable,
                ),
              if (probe.provenance case final InferenceProvenance provenance)
                ProvenancePanel(provenance: provenance),
            ],
          ),
        ),
      ),
    ),
  ),
);

String _row(WidgetTester tester, String id) =>
    tester.widget<SelectableText>(find.byKey(Key('inference-$id'))).data!;

void main() {
  test('the loader\'s provenance JSON parses field by field', () {
    final probe = InferenceProbe.fromReply({
      'id': 1,
      'ok': true,
      'provenance': loaderProvenance(),
    });
    final p = probe.provenance!;
    expect(probe.ok, isTrue);
    expect(
      [p.build, p.provider, p.reason, p.buildHash, p.ortVersion, p.ortWeb],
      [
        'jspi',
        'webgpu',
        InferenceReason.jspiWebgpu,
        'f5ff76292616a62d',
        '1.31.1',
        '1.31.1',
      ],
    );
    expect(
      [p.verified, p.threads, p.onGpu, p.isFallback],
      [true, 2, true, false],
    );
    expect(p.capabilities.adapter!.label, 'google · swiftshader · SwiftShader');
    expect(p.capabilities.adapter!.isFallback, isTrue);
    expect(p.json['path'], 'ort/1.31.1-f5ff76292616a62d/');
  });

  test('every reason code of the loader has its own reason', () {
    const codes = {
      'jspi-webgpu': InferenceReason.jspiWebgpu,
      'no-jspi': InferenceReason.noJspi,
      'no-secure-context': InferenceReason.noSecureContext,
      'no-webgpu': InferenceReason.noWebgpu,
      'no-adapter': InferenceReason.noAdapter,
      'adapter-error': InferenceReason.adapterError,
      'adapter-timeout': InferenceReason.adapterTimeout,
      'requested': InferenceReason.requested,
    };
    codes.forEach((code, reason) {
      expect(InferenceReason.fromCode(code), reason, reason: code);
    });
    expect(InferenceReason.fromCode('webnn'), InferenceReason.unknown);
    expect(InferenceReason.fromCode(''), InferenceReason.unknown);
    expect(InferenceReason.fromCode(null), InferenceReason.unknown);
  });

  test('a refusal keeps the choice made before it', () {
    final probe = InferenceProbe.fromReply({
      'id': 2,
      'ok': false,
      'error': {'code': 'unverifiable', 'message': 'no crypto.subtle'},
      'provenance': loaderProvenance({
        'build': 'cpu',
        'provider': 'wasm',
        'reason': 'no-secure-context',
        'ort_web': null,
        'verified': false,
      }),
    });
    expect(
      [probe.ok, probe.errorCode, probe.errorMessage],
      [false, 'unverifiable', 'no crypto.subtle'],
    );
    expect(probe.provenance!.isFallback, isTrue);
    expect(
      const InferenceProbe.refused('worker-failed', 'x').provenance,
      isNull,
    );
  });

  final fallbacks =
      <String, (Map<String, Object?>, Map<String, Object?>, String)>{
        'no-jspi': (
          {'build': 'asyncify', 'reason': 'no-jspi'},
          {'jspi': false},
          'WebGPU answered with an adapter, but the browser lacks WebAssembly JSPI.',
        ),
        'no-secure-context': (
          {'build': 'cpu', 'provider': 'wasm', 'reason': 'no-secure-context'},
          {'secure_context': false, 'adapter': null},
          'CPU: the page is not a secure context (HTTPS), so it has no WebGPU.',
        ),
        'no-webgpu': (
          {'build': 'cpu', 'provider': 'wasm', 'reason': 'no-webgpu'},
          {'webgpu': false, 'adapter': null},
          'CPU: this browser has no WebGPU.',
        ),
        'no-adapter': (
          {'build': 'cpu', 'provider': 'wasm', 'reason': 'no-adapter'},
          {'adapter': null},
          'CPU: WebGPU found no GPU adapter.',
        ),
        'adapter-error': (
          {'build': 'cpu', 'provider': 'wasm', 'reason': 'adapter-error'},
          {'adapter': null, 'adapter_error': 'device lost'},
          'CPU: the GPU adapter request failed.',
        ),
        'adapter-timeout': (
          {'build': 'cpu', 'provider': 'wasm', 'reason': 'adapter-timeout'},
          {'adapter': null, 'adapter_error': 'timeout'},
          'CPU: the GPU adapter did not answer in time.',
        ),
      };
  fallbacks.forEach((code, fallback) {
    testWidgets('the panel names the fallback $code', (tester) async {
      final (overrides, caps, text) = fallback;
      await _pumpPanel(
        tester,
        InferenceProbe.fromReply({
          'ok': true,
          'provenance': loaderProvenance(overrides, caps),
        }),
      );
      expect(_row(tester, 'reason'), text);
      final cpu = overrides['provider'] == 'wasm';
      expect(
        _row(tester, 'provider'),
        cpu ? 'CPU (WebAssembly)' : 'GPU (WebGPU)',
      );
      if (caps.containsKey('adapter_error')) {
        expect(_row(tester, 'adapter'), caps['adapter_error']);
      } else if (caps['adapter'] == null && caps.containsKey('adapter')) {
        expect(_row(tester, 'adapter'), 'none');
      }
    });
  });

  testWidgets('the panel shows build, ORT, adapter, isolation and threads', (
    tester,
  ) async {
    await _pumpPanel(
      tester,
      InferenceProbe.fromReply({
        'ok': true,
        'provenance': loaderProvenance({
          // The model chip's part (F4): which detector ran, its release and its hash.
          'model': {
            'name': 'yolo11n.onnx',
            'sha256': 'b' * 64,
            'size': 10,
            'release': {'tag': 'models-v3'},
          },
        }),
      }),
    );
    expect(_row(tester, 'build'), 'jspi · f5ff76292616a62d');
    expect(_row(tester, 'model'), 'yolo11n.onnx · models-v3 · bbbbbbbbbbbb');
    expect(_row(tester, 'ort'), '1.31.1');
    expect(
      _row(tester, 'reason'),
      'WebGPU answered with an adapter, and the browser has WebAssembly JSPI.',
    );
    expect(
      _row(tester, 'adapter'),
      'google · swiftshader · SwiftShader (software)',
    );
    expect(
      [
        _row(tester, 'secure'),
        _row(tester, 'isolated'),
        _row(tester, 'threads'),
        _row(tester, 'verified'),
      ],
      ['yes', 'yes', '2', 'yes'],
    );
  });

  testWidgets(
    'one thread and nothing checked yet, before a load on a page without isolation',
    (tester) async {
      await _pumpPanel(
        tester,
        InferenceProbe.fromReply({
          'ok': true,
          'provenance': loaderProvenance(
            {
              'threads': 1,
              'threads_note': 'not-isolated',
              'ort_web': null,
              'verified': false,
            },
            {'cross_origin_isolated': false},
          ),
        }),
      );
      expect(
        _row(tester, 'threads'),
        '1 (the page is not cross-origin isolated)',
      );
      expect(_row(tester, 'isolated'), 'no');
      expect(_row(tester, 'verified'), 'not loaded yet');
    },
  );

  testWidgets(
    'a refusal says why local inference is unavailable, in German too',
    (tester) async {
      final refusal = InferenceProbe.fromReply({
        'ok': false,
        'error': {'code': 'unverifiable', 'message': 'no crypto.subtle'},
        'provenance': loaderProvenance(
          {
            'build': 'cpu',
            'provider': 'wasm',
            'reason': 'no-secure-context',
            'ort_web': null,
          },
          {'secure_context': false, 'adapter': null},
        ),
      });
      await _pumpPanel(tester, refusal);
      expect(
        find.text(
          'Local inference is unavailable: its files cannot be checked without a secure context',
        ),
        findsOneWidget,
      );
      await _pumpPanel(tester, refusal, locale: const Locale('de'));
      expect(
        find.text(
          'Lokale Inferenz ist nicht verfügbar: ihre Dateien lassen sich ohne sicheren Kontext nicht prüfen',
        ),
        findsOneWidget,
      );
      expect(
        _row(tester, 'reason'),
        'CPU: Die Seite ist kein sicherer Kontext (HTTPS), daher fehlt WebGPU.',
      );
    },
  );

  testWidgets('a refusal without provenance and an unknown code still read', (
    tester,
  ) async {
    await _pumpPanel(
      tester,
      const InferenceProbe.refused('worker-failed', 'Failed to fetch'),
    );
    expect(
      find.text(
        'Local inference is unavailable: the inference worker did not start',
      ),
      findsOneWidget,
    );
    expect(find.text('worker-failed: Failed to fetch'), findsOneWidget);
    expect(find.byKey(const Key('inference-reason')), findsNothing);
    await _pumpPanel(
      tester,
      const InferenceProbe.refused(
        'version-mismatch',
        'the bundle is ORT 1.30.0',
      ),
    );
    expect(
      find.textContaining('version-mismatch: the bundle is ORT 1.30.0'),
      findsOneWidget,
      reason: 'a code without words of its own is said once',
    );
    await _pumpPanel(
      tester,
      const InferenceProbe.refused(
        notWebCode,
        'ORT Web runs in the browser build only',
      ),
    );
    expect(
      find.text(
        'Local inference is unavailable: it runs in the browser version of this app',
      ),
      findsOneWidget,
    );
  });
}
