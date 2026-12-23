import 'package:anthology/material_compatibility.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:omni_accelerant/Pages/ImageDetectionPage/provenance_panel.dart';
import 'package:omni_accelerant/l10n/app_localizations.dart';
import 'package:omni_accelerant/src/inference/inference_backend.dart';

import 'support/detect_reply.dart';
import 'support/loader_provenance.dart';

void main() {
  test('a detect answer carries the boxes, the times, the model and the placements', () {
    final probe = InferenceProbe.fromReply(detectReply());
    final detection = probe.detection!;
    expect([detection.width, detection.height], [640, 480]);
    expect(detection.detections.map((d) => '${d.label}:${d.classId}'), [
      'cat:15',
      'cat:15',
    ]);
    expect(
      [
        detection.detections.first.x1,
        detection.detections.first.y2,
        detection.detections.first.score,
      ],
      [10.5, 470.0, 0.93],
    );
    expect(detection.totalMs, 531);
    final p = probe.provenance!;
    expect(
      [p.model!.name, p.model!.release, p.model!.size],
      ['deim_dfine_n_coco', 'deim_dfine_n_coco-v2', 15540167],
    );
    expect(
      [p.session!.onProvider, p.session!.nodes, p.session!.proven],
      [717, 717, true],
    );
  });

  test('a plan or a refusal carries no detection', () {
    expect(
      InferenceProbe.fromReply({'ok': true, 'provenance': loaderProvenance()})
          .detection,
      isNull,
    );
    expect(
      InferenceProbe.fromReply({
        'ok': false,
        'error': {'code': 'model-missing', 'message': 'HTTP 404'},
        'detections': <Object>[],
      }).detection,
      isNull,
    );
  });

  testWidgets(
    'the panel names the model, its release and the nodes on the provider',
    (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          builder: anthologyMaterialBuilder,
          localizationsDelegates: const [
            AppLocalizations.delegate,
            ...anthologyLocalizationsDelegates,
          ],
          supportedLocales: AppLocalizations.supportedLocales,
          locale: const Locale('en'),
          home: Scaffold(
            body: SingleChildScrollView(
              child: ProvenancePanel(
                provenance: InferenceProbe.fromReply(detectReply()).provenance!,
              ),
            ),
          ),
        ),
      );
      String row(String id) =>
          tester.widget<SelectableText>(find.byKey(Key('inference-$id'))).data!;
      expect(
        row('model'),
        'deim_dfine_n_coco · deim_dfine_n_coco-v2 · 0bf16e851fd6',
      );
      expect(row('nodes'), '717 of 717');
    },
  );
}
