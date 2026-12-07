import 'package:anthology/material_compatibility.dart';

import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:omni_accelerant/src/camera_view/detection_stats.dart';
import 'package:omni_accelerant/Pages/StreamPage/detection_status.dart';
import 'package:omni_accelerant/l10n/app_localizations.dart';
import 'package:url_launcher/link.dart';
import 'package:omni_accelerant/src/rust/frb_generated.dart';

import 'support/fake_detector_labels.dart';

const _inView =
    '{"ok":true,"name":"Garden Cam","cat":{"in_view":true,"last_seen":1791763273,"visits":3,'
    '"recent":[{"arrived":1791763200,"stayed_s":null}]}}';
const _seenBefore =
    '{"ok":true,"name":"Garden Cam","cat":{"in_view":false,"last_seen":1791763273,"visits":3,'
    '"recent":[{"arrived":1791763088,"stayed_s":185},{"arrived":1791700000,"stayed_s":20}]}}';
const _neverSeen =
    '{"ok":true,"name":"","cat":{"in_view":false,"last_seen":null,"visits":0,"recent":[]}}';

Widget _fakeArrival(String url, String label) =>
    Text('picture $url ($label)', key: const Key('arrival'));

Future<void> _pumpLine(WidgetTester tester, Future<String?> Function() fetch) {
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
        body: DetectionStatusLine(
          fetch: fetch,
          fallbackName: 'Fallback Cam',
          arrivalImage: _fakeArrival,
        ),
      ),
    ),
  );
}

void main() {
  setUpAll(() => RustLib.initMock(api: FakeDetectorLabelsApi()));
  setUpAll(() async {
    await initializeDateFormatting('en');
    await initializeDateFormatting('de');
  });

  testWidgets(
    'a camera that takes long to answer is asked once, not every interval',
    (tester) async {
      final asked = <Completer<String?>>[];
      await _pumpLine(tester, () {
        asked.add(Completer<String?>());
        return asked.last.future;
      });
      // The fetch may take 8 s to fail; the line asks every 5 s.
      await tester.pump(const Duration(seconds: 16));
      expect(asked.length, 1);
      asked.single.complete(_neverSeen);
      await tester.pump();
      await tester.pump(const Duration(seconds: 5));
      expect(asked.length, 2);
      asked.last.complete(_neverSeen);
      await tester.pump();
    },
  );

  group('DetectionStatus.fromHealthz', () {
    test('reads how far the picture is turned, and only a quarter turn', () {
      String turned(Object rotate) =>
          '{"ok":true,"name":"","rotate":$rotate,"cat":{"in_view":false,"last_seen":null,"visits":0,"recent":[]}}';
      expect(DetectionStatus.fromHealthz(turned(180))!.rotate, 180);
      expect(DetectionStatus.fromHealthz(turned(0))!.rotate, 0);
      expect(DetectionStatus.fromHealthz(turned(45))!.rotate, isNull);
      expect(DetectionStatus.fromHealthz(turned(360))!.rotate, isNull);
      expect(DetectionStatus.fromHealthz(turned('"90"'))!.rotate, isNull);
      expect(DetectionStatus.fromHealthz(_neverSeen)!.rotate, isNull);
    });

    test('reads the name, the cat and when it was last seen', () {
      final status = DetectionStatus.fromHealthz(_seenBefore)!;
      expect(status.name, 'Garden Cam');
      expect(status.inView, isFalse);
      expect(
        status.lastSeen,
        DateTime.fromMillisecondsSinceEpoch(1791763273 * 1000),
      );
      expect(status.visits, 3);
      expect(status.recent, hasLength(2));
      expect(status.recent.first.stayed, const Duration(seconds: 185));
      expect(
        status.recent.last.arrived,
        DateTime.fromMillisecondsSinceEpoch(1791700000 * 1000),
      );
      expect(
        DetectionStatus.fromHealthz(_inView)!.recent.single.stayed,
        isNull,
      );
      expect(DetectionStatus.fromHealthz(_neverSeen)!.lastSeen, isNull);
      expect(DetectionStatus.fromHealthz(_neverSeen)!.visits, 0);
      expect(DetectionStatus.fromHealthz(_neverSeen)!.recent, isEmpty);
    });

    test('reads which arrival the clip shows, and none without one', () {
      final withClip = DetectionStatus.fromHealthz(
        _inView.replaceFirst('"visits":3', '"visits":3,"clip":1791763200'),
      )!;
      expect(withClip.clip, DateTime.fromMillisecondsSinceEpoch(1791763200000));
      expect(withClip.hasLatestClip, isTrue);
      expect(DetectionStatus.fromHealthz(_inView)!.clip, isNull);
      expect(DetectionStatus.fromHealthz(_inView)!.hasLatestClip, isFalse);
    });

    test('reads every kept clip, newest first', () {
      final status = DetectionStatus.fromHealthz(
        _inView.replaceFirst('"visits":3', '"visits":3,"clips":[30,20,"x",10]'),
      )!;
      expect(status.clips, <DateTime>[
        for (final int t in <int>[30, 20, 10])
          DateTime.fromMillisecondsSinceEpoch(t * 1000),
      ]);
      expect(DetectionStatus.fromHealthz(_inView)!.clips, isEmpty);
    });

    test('is null for anything but an ObservANT camera answer', () {
      expect(
        DetectionStatus.fromHealthz('<!DOCTYPE html><html></html>'),
        isNull,
      );
      expect(DetectionStatus.fromHealthz('{"ok":false}'), isNull);
      expect(DetectionStatus.fromHealthz('{"ok":true}'), isNull);
      expect(DetectionStatus.fromHealthz('{"ok":"yes","cat":{}}'), isNull);
      expect(DetectionStatus.fromHealthz('[]'), isNull);
    });

    test(
      'an ObservANT camera that is not ok is still one, with its problem',
      () {
        final sick = DetectionStatus.fromHealthz(
          _inView.replaceFirst(
            '"ok":true',
            '"ok":false,"problem":"no frame for 45 s"',
          ),
        )!;
        expect(sick.problem, 'no frame for 45 s');
        expect(sick.name, 'Garden Cam');
        expect(DetectionStatus.fromHealthz(_inView)!.problem, isNull);
      },
    );

    test('knows when the privacy filter pixelates the picture', () {
      final private = DetectionStatus.fromHealthz(
        _inView.replaceFirst('"ok":true', '"ok":true,"privacy":"pixelate"'),
      )!;
      expect(private.pixelated, isTrue);
      expect(DetectionStatus.fromHealthz(_inView)!.pixelated, isFalse);
      final off = DetectionStatus.fromHealthz(
        _inView.replaceFirst('"ok":true', '"ok":true,"privacy":"off"'),
      )!;
      expect(off.pixelated, isFalse);
    });
  });

  test('last seen is a time today and a date before', () {
    final now = DateTime(2026, 10, 12, 20, 0);
    expect(formatLastSeen(DateTime(2026, 10, 12, 14, 32), now, 'en'), '14:32');
    expect(
      formatLastSeen(DateTime(2026, 10, 11, 14, 32), now, 'en'),
      'Oct 11 14:32',
    );
    expect(
      formatLastSeen(DateTime(2026, 10, 11, 14, 32), now, 'de'),
      '11. Okt. 14:32',
    );
  });

  test('a stay is whole minutes, <1 below one', () {
    expect(stayMinutes(const Duration(seconds: 59)), '<1');
    expect(stayMinutes(const Duration(seconds: 60)), '1');
    expect(stayMinutes(const Duration(seconds: 185)), '3');
    expect(stayMinutes(const Duration(minutes: 95)), '95');
  });

  testWidgets('recent visits list each arrival and how long the cat stayed', (
    tester,
  ) async {
    await _pumpLine(tester, () async => _seenBefore);
    await tester.pump();
    expect(find.textContaining('Recent visits: '), findsOneWidget);
    expect(find.textContaining('(3 min) · '), findsOneWidget);
    expect(find.textContaining('(<1 min)'), findsOneWidget);
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('a visit still going on shows no stay', (tester) async {
    await _pumpLine(tester, () async => _inView);
    await tester.pump();
    expect(find.textContaining('Recent visits: '), findsOneWidget);
    expect(find.textContaining(' min)'), findsNothing);
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('a cat in view shows under ObservANT name', (tester) async {
    await _pumpLine(tester, () async => _inView);
    await tester.pump();
    expect(find.text('Garden Cam'), findsOneWidget);
    expect(find.text('Cat in view'), findsOneWidget);
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('a cat seen before shows when', (tester) async {
    await _pumpLine(tester, () async => _seenBefore);
    await tester.pump();
    expect(find.textContaining('Last seen: '), findsOneWidget);
    expect(
      find.text("picture /arrival.jpg?visit=3 (The last arrival)"),
      findsOneWidget,
    );
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('the picture changes with a new visit, not with each sighting', (
    tester,
  ) async {
    var body = _inView;
    await _pumpLine(tester, () async => body);
    await tester.pump();
    expect(find.textContaining('/arrival.jpg?visit=3 '), findsOneWidget);
    body = _inView.replaceFirst('1791763273', '1791763290');
    await tester.pump(const Duration(seconds: 5));
    expect(find.textContaining('/arrival.jpg?visit=3 '), findsOneWidget);
    body = _inView.replaceFirst('"visits":3', '"visits":4');
    await tester.pump(const Duration(seconds: 5));
    expect(find.textContaining('/arrival.jpg?visit=4 '), findsOneWidget);
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('the clip shows once it is of the newest arrival', (
    tester,
  ) async {
    // ObservANT encodes a clip some seconds after the arrival it shows.
    var body = _inView.replaceFirst(
      '"visits":3',
      '"visits":3,"clip":1791700000',
    );
    await _pumpLine(tester, () async => body);
    await tester.pump();
    expect(find.text('Watch the arrival'), findsNothing);
    body = _inView.replaceFirst('"visits":3', '"visits":3,"clip":1791763200');
    await tester.pump(const Duration(seconds: 5));
    expect(find.text('Watch the arrival'), findsOneWidget);
    final Link link = tester.widget<Link>(find.byType(Link));
    expect(link.uri.toString(), '/arrival.mp4?t=1791763200');
    expect(link.target, LinkTarget.blank);
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('earlier clips are linked beside the newest arrival\'s', (
    tester,
  ) async {
    final SemanticsHandle semantics = tester.ensureSemantics();
    // Only the newest arrival's clip: no list of earlier ones.
    var body = _inView.replaceFirst(
      '"visits":3',
      '"visits":3,"clip":1791763200,"clips":[1791763200]',
    );
    await _pumpLine(tester, () async => body);
    await tester.pump();
    expect(find.text('Watch the arrival'), findsOneWidget);
    expect(find.text('Earlier videos:'), findsNothing);

    body = _inView.replaceFirst(
      '"visits":3',
      '"visits":3,"clip":1791763200,"clips":[1791763200,1791700000,1791600000]',
    );
    await tester.pump(const Duration(seconds: 5));
    expect(find.text('Earlier videos:'), findsOneWidget);
    final List<String> links = <String>[
      for (final Link l in tester.widgetList<Link>(find.byType(Link)))
        l.uri.toString(),
    ];
    expect(links, <String>[
      '/arrival.mp4?t=1791763200',
      '/arrival.mp4?t=1791700000',
      '/arrival.mp4?t=1791600000',
    ]);
    // A screen reader hears what each earlier link plays, not a bare time.
    expect(find.bySemanticsLabel(RegExp(r'^Video from ')), findsNWidgets(2));
    // Each earlier video shows its arrival's own picture, over a film icon for one not kept.
    expect(find.byIcon(Icons.movie_outlined), findsNWidgets(2));
    expect(
      find.textContaining('picture /arrival.jpg?t=1791700000 '),
      findsOneWidget,
    );
    expect(
      find.textContaining('picture /arrival.jpg?t=1791600000 '),
      findsOneWidget,
    );
    semantics.dispose();
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('an unnamed ObservANT with no cat yet keeps the fallback name', (
    tester,
  ) async {
    await _pumpLine(tester, () async => _neverSeen);
    await tester.pump();
    expect(find.text('Fallback Cam'), findsOneWidget);
    expect(find.text('Nothing seen yet'), findsOneWidget);
    expect(find.byKey(const Key('arrival')), findsNothing);
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets(
    'a long German line wraps on a narrow phone instead of overflowing',
    (tester) async {
      tester.view.physicalSize = const Size(220, 600);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(
        MaterialApp(
          builder: anthologyMaterialBuilder,
          localizationsDelegates: const [
            AppLocalizations.delegate,
            ...anthologyLocalizationsDelegates,
          ],
          supportedLocales: AppLocalizations.supportedLocales,
          locale: const Locale('de'),
          home: Scaffold(
            body: Center(
              child: DetectionStatusLine(
                fetch: () async => _seenBefore,
                fallbackName: 'Fallback Cam',
              ),
            ),
          ),
        ),
      );
      await tester.pump();
      expect(find.textContaining('Zuletzt gesehen: '), findsOneWidget);
      expect(find.textContaining('Letzte Besuche: '), findsOneWidget);
      expect(tester.takeException(), isNull);
      await tester.pumpWidget(const SizedBox());
    },
  );

  testWidgets(
    'without an ObservANT camera behind the page only the name shows',
    (tester) async {
      await _pumpLine(tester, () async => null);
      await tester.pump();
      expect(find.text('Fallback Cam'), findsOneWidget);
      expect(find.byType(Icon), findsNothing);
      await _pumpLine(tester, () async => throw StateError('offline'));
      await tester.pump(const Duration(seconds: 5));
      expect(find.byType(Icon), findsNothing);
      await tester.pumpWidget(const SizedBox());
    },
  );

  testWidgets(
    'behind another tab it polls nothing, and polls at once on return',
    (tester) async {
      var polls = 0;
      var shown = true;
      late StateSetter flip;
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
            body: StatefulBuilder(
              builder: (context, setState) {
                flip = setState;
                // What go_router's indexed stack does to a branch that is not shown.
                return TickerMode(
                  enabled: shown,
                  child: DetectionStatusLine(
                    fetch: () async {
                      polls++;
                      return _inView;
                    },
                    fallbackName: 'Fallback Cam',
                    arrivalImage: _fakeArrival,
                  ),
                );
              },
            ),
          ),
        ),
      );
      await tester.pump();
      expect(polls, 1);
      flip(() => shown = false);
      await tester.pump();
      await tester.pump(const Duration(seconds: 30));
      expect(polls, 1, reason: 'no poll while hidden');
      flip(() => shown = true);
      await tester.pump();
      await tester.pump();
      expect(polls, 2);
      await tester.pump(const Duration(seconds: 5));
      expect(polls, 3);
      await tester.pumpWidget(const SizedBox());
    },
  );

  testWidgets('a pixelating camera says so above the cat', (tester) async {
    await _pumpLine(
      tester,
      () async =>
          _inView.replaceFirst('"ok":true', '"ok":true,"privacy":"pixelate"'),
    );
    await tester.pump();
    expect(
      find.text(
        'Privacy filter on: everything but the detected animals is pixelated',
      ),
      findsOneWidget,
    );
    expect(find.byIcon(Icons.blur_on), findsOneWidget);
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets(
    "the remote chip names what runs ObservANT's model, gone while unreachable",
    (tester) async {
      const Key chip = ValueKey<String>('remoteInferenceProvider');
      String? body = _inView.replaceFirst(
        '"ok":true',
        '"ok":true,"backend":"ort","execution_provider":"directml","model":"yolov8n.onnx"',
      );
      await _pumpLine(tester, () async => body);
      await tester.pump();
      expect(
        tester.widget<Text>(find.byKey(chip)).data,
        'ort on directml · yolov8n.onnx',
      );
      // TP-W9.2: ObservANT's engine shows in the same stats line as the local cameras'.
      expect(find.byType(DetectionStats), findsOneWidget);
      body = null;
      await tester.pump(const Duration(seconds: 5));
      expect(find.byKey(chip), findsNothing);
      body = _inView.replaceFirst(
        '"ok":true',
        '"ok":true,"backend":null,"execution_provider":null',
      );
      await tester.pump(const Duration(seconds: 5));
      expect(find.text('Cat in view'), findsOneWidget);
      expect(find.byKey(chip), findsNothing);
      await tester.pumpWidget(const SizedBox());
    },
  );

  testWidgets(
    'the boxes ObservANT draws into the picture count in the shared stats line',
    (tester) async {
      await _pumpLine(
        tester,
        () async =>
            '{"ok":true,"name":"Garden Cam","backend":"ort","execution_provider":"cpu",'
            '"detection":{"in_view":true,"visits":1,"boxes":[[0.1,0.1,0.4,0.5],[0.5,0.5,0.9,0.9]]}}',
      );
      await tester.pump();
      expect(find.text('2 found'), findsOneWidget);
      await tester.pumpWidget(const SizedBox());
    },
  );

  testWidgets('a camera with a problem says so above the cat', (tester) async {
    await _pumpLine(
      tester,
      () async => _inView.replaceFirst(
        '"ok":true',
        '"ok":false,"problem":"no camera found, streaming a test pattern"',
      ),
    );
    await tester.pump();
    expect(
      find.text(
        'The camera has a problem: no camera found, streaming a test pattern',
      ),
      findsOneWidget,
    );
    expect(find.byIcon(Icons.warning_amber), findsOneWidget);
    expect(find.text('Cat in view'), findsOneWidget);
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets(
    'an ObservANT camera that stops answering says since when, and recovers',
    (tester) async {
      String? body = _seenBefore;
      await _pumpLine(tester, () async => body);
      await tester.pump();
      expect(find.textContaining('Last seen'), findsOneWidget);
      body = null;
      await tester.pump(const Duration(seconds: 5));
      expect(find.textContaining('Camera unreachable since '), findsOneWidget);
      expect(find.byIcon(Icons.cloud_off), findsOneWidget);
      // What it said last stays: its name and its visits.
      expect(find.text('Garden Cam'), findsOneWidget);
      expect(find.textContaining('Recent visits'), findsOneWidget);
      body = _seenBefore;
      await tester.pump(const Duration(seconds: 5));
      expect(find.textContaining('Camera unreachable'), findsNothing);
      expect(find.textContaining('Last seen'), findsOneWidget);
      await tester.pumpWidget(const SizedBox());
    },
  );

  testWidgets('more than three visits fold out on a tap', (tester) async {
    final visits = [
      for (var i = 0; i < 5; i++)
        '{"arrived":${1791763000 - i * 600},"stayed_s":60}',
    ].join(',');
    await _pumpLine(
      tester,
      () async =>
          '{"ok":true,"name":"Garden Cam","cat":{"in_view":false,"last_seen":1791763060,'
          '"visits":5,"recent":[$visits]}}',
    );
    await tester.pump();
    String line() =>
        tester.widget<Text>(find.textContaining('Recent visits')).data!;
    expect(' · '.allMatches(line()), hasLength(2));
    await tester.tap(find.text('All 5 visits'));
    await tester.pump();
    expect(' · '.allMatches(line()), hasLength(4));
    await tester.tap(find.text('Fewer visits'));
    await tester.pump();
    expect(' · '.allMatches(line()), hasLength(2));
    await tester.pumpWidget(const SizedBox());
  });

  test('reads ObservANT\'s detection, and an older camera\'s cat', () {
    final current = DetectionStatus.fromHealthz(
      '{"ok":true,"name":"A","classes":["cat","dog"],'
      '"detection":{"in_view":true,"visits":2}}',
    )!;
    expect(current.inView, isTrue);
    expect(current.visits, 2);
    expect(current.classes, ['cat', 'dog']);
    final older = DetectionStatus.fromHealthz(
      '{"ok":true,"name":"B","cat":{"in_view":false,"visits":5}}',
    )!;
    expect(older.visits, 5);
    expect(older.classes, ['cat']);
  });

  testWidgets(
    'it names what is there now, and each visit once more than one class counts',
    (tester) async {
      const dogNow =
          '{"ok":true,"name":"A","classes":["cat","dog"],'
          '"detection":{"in_view":true,"visits":2,"recent":['
          '{"arrived":1791763200,"stayed_s":null,"class":"dog"},'
          '{"arrived":1791760000,"stayed_s":120,"class":"cat"}]}}';
      await _pumpLine(tester, () async => dogNow);
      await tester.pump();
      expect(find.text('Dog in view'), findsOneWidget);
      final visits = find.textContaining('Recent visits: Dog ');
      expect(visits, findsOneWidget);
      expect(
        tester.widget<Text>(visits).data,
        matches(RegExp(r'^Recent visits: Dog .+ · Cat .+ \(2 min\)$')),
      );
      await tester.pumpWidget(const SizedBox());

      // Cats only: the name on every visit would say nothing.
      const catsOnly =
          '{"ok":true,"name":"A","classes":["cat"],'
          '"detection":{"in_view":false,"visits":1,"recent":['
          '{"arrived":1791760000,"stayed_s":120,"class":"cat"}]}}';
      await _pumpLine(tester, () async => catsOnly);
      await tester.pump();
      expect(find.textContaining('Recent visits: Cat'), findsNothing);
      expect(find.textContaining('Recent visits: '), findsOneWidget);
      await tester.pumpWidget(const SizedBox());
    },
  );

  testWidgets('a black picture says it is too dark rather than look healthy', (
    tester,
  ) async {
    const dark =
        '{"ok":true,"name":"A","dark":true,'
        '"detection":{"in_view":false,"last_seen":1791763273,"visits":1}}';
    expect(DetectionStatus.fromHealthz(dark)!.dark, isTrue);
    expect(DetectionStatus.fromHealthz(_inView)!.dark, isFalse);
    await _pumpLine(tester, () async => dark);
    await tester.pump();
    expect(find.textContaining('Too dark'), findsOneWidget);
    expect(find.byIcon(Icons.nights_stay), findsOneWidget);
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('the line names what is in view, in the page\'s language', (
    tester,
  ) async {
    const both =
        '{"ok":true,"name":"A","classes":["cat","dog"],'
        '"detection":{"in_view":true,"visits":1}}';
    await tester.pumpWidget(
      MaterialApp(
        builder: anthologyMaterialBuilder,
        localizationsDelegates: const [
          AppLocalizations.delegate,
          ...anthologyLocalizationsDelegates,
        ],
        supportedLocales: AppLocalizations.supportedLocales,
        locale: const Locale('de'),
        home: Scaffold(
          body: DetectionStatusLine(
            fetch: () async => both,
            fallbackName: 'X',
            arrivalImage: _fakeArrival,
          ),
        ),
      ),
    );
    await tester.pump();
    expect(find.text('Katze / Hund im Bild'), findsOneWidget);
    await tester.pumpWidget(const SizedBox());
  });

  group('turning the picture from the status line', () {
    String turned(int rotate) =>
        '{"ok":true,"name":"Garden Cam","rotate":$rotate,"cat":{"in_view":false,"last_seen":null,"visits":0,"recent":[]}}';

    Widget line({
      required Future<String?> Function() fetch,
      Future<bool> Function(Map<String, Object> update)? save,
    }) => MaterialApp(
      builder: anthologyMaterialBuilder,
      localizationsDelegates: const [
        AppLocalizations.delegate,
        ...anthologyLocalizationsDelegates,
      ],
      supportedLocales: AppLocalizations.supportedLocales,
      locale: const Locale('en'),
      home: Scaffold(
        body: DetectionStatusLine(
          fetch: fetch,
          fallbackName: 'Fallback Cam',
          arrivalImage: _fakeArrival,
          saveSettings: save,
        ),
      ),
    );

    // A camera that keeps what it is sent, as ObservANT keeps settings.json, and reports it on the next read.
    Future<List<Map<String, Object>>> pumpCamera(
      WidgetTester tester, {
      required int start,
      bool saves = true,
    }) async {
      final posted = <Map<String, Object>>[];
      var rotate = start;
      await tester.pumpWidget(
        line(
          fetch: () async => turned(rotate),
          save: (update) async {
            posted.add(update);
            if (saves) {
              rotate = update['rotate']! as int;
            }
            return saves;
          },
        ),
      );
      await tester.pump();
      return posted;
    }

    testWidgets(
      'a quarter turn right from 270 wraps to 0, left from 0 to 270',
      (tester) async {
        final posted = await pumpCamera(tester, start: 270);
        await tester.tap(find.byKey(const Key('rotate-right')));
        await tester.pump();
        await tester.tap(find.byKey(const Key('rotate-left')));
        await tester.pump();
        expect(posted, <Map<String, Object>>[
          <String, Object>{'rotate': 0},
          <String, Object>{'rotate': 270},
        ]);
        await tester.pumpWidget(const SizedBox());
      },
    );

    testWidgets(
      'each turn starts from what the camera kept, so two right turns are 90 then 180',
      (tester) async {
        final posted = await pumpCamera(tester, start: 0);
        for (var i = 0; i < 2; i++) {
          await tester.tap(find.byKey(const Key('rotate-right')));
          await tester.pump();
        }
        expect(posted, <Map<String, Object>>[
          <String, Object>{'rotate': 90},
          <String, Object>{'rotate': 180},
        ]);
        await tester.pumpWidget(const SizedBox());
      },
    );

    testWidgets('a save the camera refuses says so', (tester) async {
      await pumpCamera(tester, start: 0, saves: false);
      await tester.tap(find.byKey(const Key('rotate-right')));
      await tester.pump();
      expect(find.text('Could not save'), findsOneWidget);
      await tester.pumpWidget(const SizedBox());
    });

    testWidgets(
      'without saveSettings, or from a camera that does not say its rotation, there is no button',
      (tester) async {
        await tester.pumpWidget(line(fetch: () async => turned(90)));
        await tester.pump();
        expect(find.byKey(const Key('rotate-left')), findsNothing);
        // A fresh tree, or the state would keep the last camera's rotation until its next read.
        await tester.pumpWidget(const SizedBox());
        await tester.pumpWidget(
          line(fetch: () async => _neverSeen, save: (_) async => true),
        );
        await tester.pump();
        expect(find.byKey(const Key('rotate-left')), findsNothing);
        await tester.pumpWidget(const SizedBox());
        await pumpCamera(tester, start: 0);
        expect(find.byKey(const Key('rotate-right')), findsOneWidget);
        await tester.pumpWidget(const SizedBox());
      },
    );
  });

  testWidgets(
    'with nothing behind the page the poll slows to a minute, and an answer brings back 5 s',
    (tester) async {
      var fetches = 0;
      String? answer;
      await _pumpLine(tester, () async {
        fetches++;
        return answer;
      });
      for (var second = 0; second < 600; second++) {
        await tester.pump(const Duration(seconds: 1));
      }
      // Every 5 s would be 121; growing to a minute after three misses leaves 15.
      expect(fetches, lessThanOrEqualTo(16));
      answer = _neverSeen;
      await tester.pump(const Duration(seconds: 60));
      final afterAnswer = fetches;
      await tester.pump(const Duration(seconds: 5));
      expect(fetches, afterAnswer + 1);
      await tester.pumpWidget(const SizedBox.shrink());
    },
  );
}
