import 'package:anthology/material_compatibility.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:omni_accelerant/Pages/StreamPage/camera_peers.dart';
import 'package:omni_accelerant/Pages/StreamPage/detection_status.dart';
import 'package:omni_accelerant/l10n/app_localizations.dart';
import 'package:url_launcher/link.dart';

const _own =
    '{"ok":true,"name":"Büro","peers":["http://10.0.0.2:8080/","http://10.0.0.3:8080"],'
    '"cat":{"in_view":false,"last_seen":null,"visits":0,"recent":[]}}';
const _trough =
    '{"ok":true,"name":"Futtertrog","peers":[],'
    '"cat":{"in_view":true,"last_seen":1791763273,"visits":3,"recent":[]}}';

Widget _fakePicture(String url) => Text('picture $url');

Future<void> _pump(
  WidgetTester tester,
  Future<String?> Function() own,
  Map<String, String?> others, {
  List<String>? asked,
}) {
  return tester.pumpWidget(
    MaterialApp(
      builder: anthologyMaterialBuilder,
      localizationsDelegates: const [
        AppLocalizations.delegate,
        ...anthologyLocalizationsDelegates,
      ],
      supportedLocales: AppLocalizations.supportedLocales,
      locale: const Locale('en'),
      home: Scaffold(
        body: CameraPeers(
          fetchOwn: own,
          fetchFrom: (url) async {
            asked?.add(url);
            return others[url];
          },
          picture: _fakePicture,
        ),
      ),
    ),
  );
}

void main() {
  setUpAll(() async {
    await initializeDateFormatting('en');
  });

  test('a /healthz names its peers', () {
    expect(DetectionStatus.fromHealthz(_own)!.peers, [
      'http://10.0.0.2:8080/',
      'http://10.0.0.3:8080',
    ]);
    expect(DetectionStatus.fromHealthz(_trough)!.peers, isEmpty);
  });

  testWidgets('an ObservANT camera without peers shows no overview', (
    tester,
  ) async {
    await _pump(tester, () async => _trough, const {});
    await tester.pump();
    expect(find.text('Other cameras'), findsNothing);
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets(
    'each peer shows its name, picture and cat, or that it is not reachable',
    (tester) async {
      final asked = <String>[];
      await _pump(tester, () async => _own, const {
        'http://10.0.0.2:8080/healthz': _trough,
      }, asked: asked);
      await tester.pump();
      expect(asked, [
        'http://10.0.0.2:8080/healthz',
        'http://10.0.0.3:8080/healthz',
      ]);
      expect(find.text('Other cameras'), findsOneWidget);
      expect(find.text('Futtertrog'), findsOneWidget);
      expect(find.text('Cat in view'), findsOneWidget);
      expect(
        find.textContaining('picture http://10.0.0.2:8080/snapshot.jpg'),
        findsOneWidget,
      );
      // The silent one keeps its place, named by its address, with no picture.
      expect(find.text('10.0.0.3'), findsOneWidget);
      expect(find.text('Not reachable'), findsOneWidget);
      expect(find.textContaining('picture http://10.0.0.3:8080'), findsNothing);
      final links = [
        for (final l in tester.widgetList<Link>(find.byType(Link)))
          l.uri.toString(),
      ];
      expect(links, [
        'http://10.0.0.2:8080/#/stream',
        'http://10.0.0.3:8080/#/stream',
      ]);
      await tester.pumpWidget(const SizedBox());
    },
  );

  testWidgets(
    'only a plain http or https origin is asked, pictured and linked',
    (tester) async {
      final asked = <String>[];
      await _pump(
        tester,
        () async =>
            '{"ok":true,"name":"Büro","peers":["http://[bad","javascript:alert(1)",'
            '"http://me:secret@10.0.0.4","http://10.0.0.5/x?y=1","ws://10.0.0.6",'
            '"http://10.0.0.2:8080/","http://10.0.0.2:8080"],'
            '"cat":{"in_view":false,"last_seen":null,"visits":0,"recent":[]}}',
        const {'http://10.0.0.2:8080/healthz': _trough},
        asked: asked,
      );
      await tester.pump();
      expect(tester.takeException(), isNull);
      expect(asked, ['http://10.0.0.2:8080/healthz']);
      expect(
        [
          for (final l in tester.widgetList<Link>(find.byType(Link)))
            '${l.uri}',
        ],
        ['http://10.0.0.2:8080/#/stream'],
      );
      await tester.pumpWidget(const SizedBox());
    },
  );
  testWidgets('the overview refreshes on its interval', (tester) async {
    final others = <String, String?>{'http://10.0.0.2:8080/healthz': null};
    await _pump(tester, () async => _own, others);
    await tester.pump();
    expect(find.text('Not reachable'), findsNWidgets(2));
    others['http://10.0.0.2:8080/healthz'] = _trough;
    await tester.pump(const Duration(seconds: 10));
    await tester.pump();
    expect(find.text('Not reachable'), findsOneWidget);
    expect(find.text('Futtertrog'), findsOneWidget);
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets(
    'the own ObservANT is asked once, and one without peers stops asking',
    (tester) async {
      var own = 0;
      var others = 0;
      Future<void> pump(String body) => tester.pumpWidget(
        MaterialApp(
          builder: anthologyMaterialBuilder,
          localizationsDelegates: const [
            AppLocalizations.delegate,
            ...anthologyLocalizationsDelegates,
          ],
          supportedLocales: AppLocalizations.supportedLocales,
          home: Scaffold(
            body: CameraPeers(
              fetchOwn: () async {
                own++;
                return body;
              },
              fetchFrom: (url) async {
                others++;
                return _trough;
              },
              picture: _fakePicture,
            ),
          ),
        ),
      );
      await pump(_own);
      await tester.pump(const Duration(seconds: 30));
      // Its peers come from its config: asked once, while the peers are asked every 10 s.
      expect(own, 1);
      expect(others, 2 * 4);
      await tester.pumpWidget(const SizedBox());
      own = 0;
      others = 0;
      await pump(_trough);
      await tester.pump(const Duration(seconds: 30));
      expect(own, 1);
      expect(others, 0);
      await tester.pumpWidget(const SizedBox());
    },
  );

  testWidgets('an own ObservANT that does not answer yet is asked again', (
    tester,
  ) async {
    String? body;
    await _pump(tester, () async => body, const {});
    await tester.pump();
    expect(find.text('Other cameras'), findsNothing);
    body = _own;
    await tester.pump(const Duration(seconds: 10));
    await tester.pump();
    expect(find.text('Other cameras'), findsOneWidget);
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('an answer that is no ObservANT stops the asking for good', (
    tester,
  ) async {
    var fetches = 0;
    await _pump(tester, () async {
      fetches++;
      return '<!doctype html><title>OmniAccelerANT</title>';
    }, const {});
    await tester.pump(const Duration(minutes: 2));
    expect(fetches, 1);
    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets('a silent own ObservANT is asked less and less often', (
    tester,
  ) async {
    var fetches = 0;
    await _pump(tester, () async {
      fetches++;
      return null;
    }, const {});
    for (var second = 0; second < 600; second++) {
      await tester.pump(const Duration(seconds: 1));
    }
    expect(fetches, lessThanOrEqualTo(16));
    await tester.pumpWidget(const SizedBox.shrink());
  });
}
