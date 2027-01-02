// Two stores over the one download of the core, and what becomes of an unpacked model.
@TestOn('vm')
library;

import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:omni_accelerant/Pages/AiPlaygroundPage/language_models.dart';
import 'package:omni_accelerant/Pages/AiPlaygroundPage/native_model_store.dart';
import 'package:omni_accelerant/src/knowledge/meaning_model.dart';
import 'package:omni_accelerant/src/rust/api/text_models.dart';
import 'package:omni_accelerant/src/rust/frb_generated.dart';
import 'package:omni_accelerant/src/storage/folder_io.dart';

import 'support/fake_models.dart';

NativeModelStore _talking() {
  final NativeModelStore store = NativeModelStore(root: () async => '/llm');
  addTearDown(store.dispose);
  return store;
}

void main() {
  final FakeModels core = FakeModels();
  setUpAll(() => RustLib.initMock(api: core));
  setUp(core.reset);

  test(
    'the model for the meaning is never offered as one that talks',
    () async {
      final NativeModelStore talking = _talking();
      final NativeModelStore meaning = meaningModelStore();
      addTearDown(meaning.dispose);
      await talking.load();
      expect(talking.catalog, <TextModelEntry>[talkingEntry]);
      expect(meaning.offers(), <TextModelEntry>[meaningEntry]);
      expect(
        modelArchiveBytes.keys.toSet().intersection(
          meaningArchiveBytes.keys.toSet(),
        ),
        isEmpty,
      );
    },
  );

  test('their sizes are known for the models of the lock', () {
    final File lock = File('third_party/OxidANT/resources/models/meaning.lock');
    if (!lock.existsSync()) {
      return markTestSkipped("OxidANT's pin has no meaning.lock yet");
    }
    expect(<String>[
      for (final String line in lock.readAsLinesSync())
        if (line.isNotEmpty && !line.startsWith('#')) line.split(' ').first,
    ], <String>[...meaningArchiveBytes.keys, ...scanArchiveBytes.keys]);
  });

  test('a second download waits for the first, and says so', () async {
    final NativeModelStore talking = _talking();
    final NativeModelStore meaning = meaningStore();
    await talking.load();
    await meaning.load();
    final Future<String?> first = talking.download(talkingEntry);
    final Future<String?> second = meaning.download(meaningEntry);
    expect((talking.waits, meaning.waits), (false, true));
    expect(core.log, <String>['download ${talkingEntry.name}']);
    core.done('/llm/smol');
    expect(await first, '/llm/smol');
    expect(meaning.waits, isFalse);
    expect(core.log.last, 'download ${meaningEntry.name}');
    core.done('/models/meaning/m');
    expect(await second, '/models/meaning/m');
    expect(meaning.installed, <String, String>{
      meaningEntry.file: '/models/meaning/m',
    });
  });

  test('a cancel while it waits leaves the running one alone', () async {
    final NativeModelStore talking = _talking();
    final NativeModelStore meaning = meaningStore();
    await talking.load();
    await meaning.load();
    final Future<String?> first = talking.download(talkingEntry);
    final Future<String?> second = meaning.download(meaningEntry);
    meaning.cancel();
    expect(await second, isNull);
    expect(meaning.failure?.kind, TextModelFailureKind.cancelled);
    expect(core.log, isNot(contains('cancel')));
    core.done('/llm/smol');
    expect(await first, '/llm/smol');
    expect(core.log, hasLength(1), reason: 'nobody waits any more');
  });

  test('a cancel over a dead connection is seen at once, and is no other '
      'failure', () async {
    core.lingers = true;
    final NativeModelStore meaning = meaningStore();
    await meaning.load();
    final Future<String?> fetched = meaning.download(meaningEntry);
    int told = 0;
    meaning
      ..addListener(() => told++)
      ..cancel()
      ..cancel();
    expect((meaning.ends, told), (true, 1));
    expect(core.log.skip(1), <String>['cancel']);
    core.fail(TextModelFailureKind.unreachable);
    expect(await fetched, isNull);
    expect(meaning.ends, isFalse);
    expect(meaning.failure?.kind, TextModelFailureKind.cancelled);
    expect(meaning.error, isNull);
  });

  test('a panic after a cancel is no failure either', () async {
    core.lingers = true;
    final NativeModelStore meaning = meaningStore();
    await meaning.load();
    final Future<String?> fetched = meaning.download(meaningEntry);
    meaning.cancel();
    core.breakOff();
    await fetched;
    expect(meaning.failure?.kind, TextModelFailureKind.cancelled);
    expect(meaning.error, isNull);
  });

  test('a cancel that the core forgot as it began is said again', () async {
    core.lingers = true;
    final NativeModelStore meaning = meaningStore();
    await meaning.load();
    final Future<String?> fetched = meaning.download(meaningEntry);
    meaning.cancel();
    core.progress(0);
    await pumpEventQueue();
    expect(core.log.skip(1), <String>['cancel', 'cancel']);
    core.fail(TextModelFailureKind.cancelled);
    await fetched;
  });

  test('a page that goes with its download makes room for the next', () async {
    final NativeModelStore talking = NativeModelStore(root: () async => '/llm');
    final NativeModelStore meaning = meaningStore();
    await talking.load();
    await meaning.load();
    final Future<String?> first = talking.download(talkingEntry);
    final Future<String?> second = meaning.download(meaningEntry);
    talking.dispose();
    expect(await first, isNull);
    expect(core.log, <String>[
      'download ${talkingEntry.name}',
      'cancel',
      'download ${meaningEntry.name}',
    ]);
    core.done('/models/meaning/m');
    expect(await second, '/models/meaning/m');
  });

  group('an unpacked model', () {
    late Directory own;
    late Directory model;

    setUp(() {
      own = Directory.systemTemp.createTempSync('meaning-model');
      addTearDown(() => own.deleteSync(recursive: true));
      model = Directory('${own.path}/m')..createSync();
      File('${model.path}/weights').writeAsBytesSync(List<int>.filled(3000, 1));
      Directory('${model.path}/more').createSync();
      File('${model.path}/more/words').writeAsBytesSync(<int>[1, 2]);
      core.installed = <String, String>{meaningEntry.file: model.path};
    });

    test('says how much room it takes, and goes on request', () async {
      final NativeModelStore store = meaningStore();
      await store.load();
      expect(store.roomOf(meaningEntry), 3002);
      expect(store.remove(meaningEntry), isTrue);
      expect(own.listSync(), isEmpty);
      expect(store.installed, isEmpty);
      expect(store.roomOf(meaningEntry), 0);
      expect(store.remove(meaningEntry), isTrue, reason: 'it is gone');
    });

    test('stays whole when it cannot go', () async {
      final NativeModelStore store = meaningStore();
      await store.load();
      // The name it is moved to is taken by a file, which refuses the move on every system as an open file does on Windows.
      final File inTheWay = File('${model.path}.old')..createSync();
      expect(store.remove(meaningEntry), isFalse);
      expect(store.roomOf(meaningEntry), 3002);
      expect(store.installed, isNotEmpty);
      inTheWay.deleteSync();
      expect(store.remove(meaningEntry), isTrue);
    });

    test('left half deleted by an earlier run is cleared away', () async {
      final NativeModelStore store = meaningStore();
      await store.load();
      Directory('${model.path}.old').createSync();
      File('${model.path}.old/rest').createSync();
      expect(store.remove(meaningEntry), isTrue);
      expect(own.listSync(), isEmpty);
    });

    test('that was moved and not deleted goes at the next try', () {
      model.renameSync('${model.path}.old');
      expect(eraseFolder(model.path), isTrue);
      expect(own.listSync(), isEmpty);
    });
  });

  group('what a cut download left', () {
    late Directory own;
    setUp(() {
      own = Directory.systemTemp.createTempSync('meaning-rest');
      addTearDown(() => own.deleteSync(recursive: true));
    });
    List<String> left() => <String>[
      for (final FileSystemEntity entity in own.listSync())
        entity.uri.pathSegments.lastWhere((String name) => name.isNotEmpty),
    ]..sort();

    test('goes at the next start, and nothing else does', () async {
      const List<String> others = <String>[
        '.git',
        '.meaning-cpu',
        '.other-cpu.tar.xz.part',
        'meaning-cpu.tar.xz.part',
      ];
      for (final String name in <String>[
        '.${meaningEntry.file}.part',
        ...others,
      ]) {
        File('${own.path}/$name')
          ..createSync()
          ..setLastModifiedSync(DateTime(2026));
      }
      final NativeModelStore store = NativeModelStore(
        root: () async => own.path,
        offers: () => const <TextModelEntry>[meaningEntry],
      );
      addTearDown(store.dispose);
      await store.load();
      expect(left(), others);
      // Another window of the app may be writing this one.
      File('${own.path}/.${meaningEntry.file}.part').createSync();
      final NativeModelStore next = NativeModelStore(
        root: () async => own.path,
        offers: () => const <TextModelEntry>[meaningEntry],
      );
      addTearDown(next.dispose);
      await next.load();
      expect(left(), contains('.${meaningEntry.file}.part'));
    });

    test('goes too where it is a half unpacked folder', () {
      final RegExp rest = NativeModelStore.leftoverOf(meaningEntry);
      Directory('${own.path}/.meaning-cpu.4711.99.0/meaning-cpu')
          .createSync(recursive: true);
      clearLeftovers(own.path, rest);
      expect(left(), hasLength(1), reason: 'it is a minute old');
      clearLeftovers(
        own.path,
        rest,
        now: DateTime.now().add(const Duration(hours: 2)),
      );
      expect(left(), isEmpty);
    });
  });
}
