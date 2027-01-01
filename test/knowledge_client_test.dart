// What stands between the page and the core: where the index lies, which file opens, and what this computer offers.
@TestOn('vm')
library;

import 'dart:convert';
import 'dart:io';

import 'package:anthology_test_support/fake_file_actions.dart';
import 'package:flutter/services.dart' show MethodChannel;
import 'package:flutter_test/flutter_test.dart';
import 'package:omni_accelerant/src/knowledge/knowledge_client.dart';
import 'package:omni_accelerant/src/knowledge/knowledge_figures.dart';
import 'package:omni_accelerant/src/knowledge/knowledge_host_stub.dart'
    if (dart.library.io) 'package:omni_accelerant/src/knowledge/knowledge_host_io.dart';
import 'package:omni_accelerant/src/knowledge/knowledge_memory.dart';
import 'package:omni_accelerant/src/rust/api/knowledge.dart';
import 'package:omni_accelerant/src/rust/frb_generated.dart';
import 'package:omni_accelerant/src/storage/text_store.dart';

import 'support/fake_knowledge.dart';

class _Core extends Fake implements RustLibApi {
  KnowledgeFile file = KnowledgeFile(
    id: 7,
    source: 'Papers',
    path: 'a/letter.pdf',
    fullPath: '/home/me/Papers/a/letter.pdf',
    kind: KnowledgeFileKind.pdf,
    state: KnowledgeFileState.read,
    bytes: BigInt.one,
    modifiedMs: 0,
    mayOpen: true,
  );
  final List<String> opened = <String>[];

  @override
  Future<KnowledgeFile> crateApiKnowledgeKnowledgeFile({
    required int id,
  }) async => file;

  @override
  Future<void> crateApiKnowledgeKnowledgeOpen({
    required String dir,
    KnowledgeMeaningModel? meaning,
  }) async => opened.add(dir);
}

class _NoProgram extends FakeFileActions {
  @override
  Future<void> openPath(String path) async =>
      throw StateError('No application opened the path');
}

class _Broken implements TextStore {
  @override
  Future<String?> read() async => throw const FileSystemException('gone');

  @override
  Future<void> write(String text) async =>
      throw const FileSystemException('full');
}

/// An Ollama that lists [models]; the address it listens at.
Future<String> _ollama(Object? models) async {
  final HttpServer server = await HttpServer.bind(
    InternetAddress.loopbackIPv4,
    0,
  );
  addTearDown(() => server.close(force: true));
  server.listen((HttpRequest request) async {
    expect(request.uri.path, '/api/tags');
    request.response.write(jsonEncode(<String, Object?>{'models': models}));
    await request.response.close();
  });
  return 'http://127.0.0.1:${server.port}';
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  final _Core core = _Core();
  setUpAll(() {
    HttpOverrides.global = null;
    RustLib.initMock(api: core);
  });

  test('a file opens only where that is safe, else its folder', () async {
    final FakeFileActions files = FakeFileActions();
    final BridgeKnowledgeClient client = BridgeKnowledgeClient(files: files);
    await client.show(7);
    core.file = file(7, path: 'a/page.html', mayOpen: false);
    await client.show(7);
    expect(files.openedPaths, <String>[
      '/home/me/Papers/a/letter.pdf',
      '/home/me/Papers/a/',
    ]);
  });

  group('a file that does not open', () {
    late Directory papers;
    final BridgeKnowledgeClient client = BridgeKnowledgeClient(
      files: _NoProgram(),
    );

    setUp(() async {
      papers = await Directory.systemTemp.createTemp('papers');
      final String slash = Platform.pathSeparator;
      core.file = KnowledgeFile(
        id: 7,
        source: 'Papers',
        path: 'letter.pdf',
        fullPath: '${papers.path}${slash}letter.pdf',
        kind: KnowledgeFileKind.pdf,
        state: KnowledgeFileState.read,
        bytes: BigInt.one,
        modifiedMs: 0,
        mayOpen: true,
      );
    });
    tearDown(() async {
      if (papers.existsSync()) await papers.delete(recursive: true);
    });

    test('is told to be in a folder that is away', () async {
      await papers.delete();
      await expectLater(
        client.show(7),
        throwsA(refusal(KnowledgeFailureKind.folderMissing)),
      );
    });

    test('is told to be gone from a folder that is there', () async {
      await expectLater(
        client.show(7),
        throwsA(refusal(KnowledgeFailureKind.noSuchFile)),
      );
    });

    test('is a fault of its program where it is there', () async {
      await File(core.file.fullPath).writeAsString('letter');
      await expectLater(client.show(7), throwsStateError);
    });
  });

  test('a path is cut at either slash', () {
    expect(folderOf(r'\\server\share\a\b.pdf'), r'\\server\share\a\');
    expect(folderOf('/a/b.pdf'), '/a/');
    expect(folderOf('/b.pdf'), '/');
    // `E:` alone is no address of a folder.
    final String drive = folderOf(r'E:\offer.html');
    expect(Uri.file(drive, windows: true).toString(), 'file:///E:/');
    expect(nameOf(r'D:\My papers\'), 'My papers');
    expect(nameOf('/home/me/Papers'), 'Papers');
  });

  test("the index lies in the app's own data folder", () async {
    final Directory own = await Directory.systemTemp.createTemp('own-data');
    addTearDown(() => own.delete(recursive: true));
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(
          const MethodChannel('plugins.flutter.io/path_provider'),
          (_) async => own.path,
        );
    final BridgeKnowledgeClient client = BridgeKnowledgeClient();
    expect(await client.started(), isFalse);
    expect(own.listSync(), isEmpty, reason: 'asking makes nothing');
    await client.open();
    expect(core.opened.single, '${own.path}${Platform.pathSeparator}knowledge');
    Directory(core.opened.single).createSync();
    expect(await client.started(), isTrue);
  });

  test('the room left on a disk is asked of the system', () {
    final int? free = freeBytes(Directory.systemTemp.path);
    expect(free, greaterThan(1000000));
    // The same as `df` says, give or take what other programs write meanwhile.
    final ProcessResult df = Process.runSync('df', <String>[
      '--output=avail',
      '-B1',
      Directory.systemTemp.path,
    ]);
    final int said = int.parse('${df.stdout}'.trim().split('\n').last.trim());
    expect((free! - said).abs(), lessThan(1000000000));
    expect(freeBytes('/no/such/folder'), isNull);
  });

  test('Ollama offers a model for meaning, never one of a cloud', () async {
    final String server = await _ollama(<Object?>[
      <String, Object?>{'name': 'qwen3:4b'},
      <String, Object?>{
        'name': 'bge-m3:cloud',
        'remote_host': 'https://ollama.com:443',
      },
      <String, Object?>{'name': 'nomic-embed-text:latest'},
    ]);
    expect(await ollamaModels(server), <String>[
      'qwen3:4b',
      'nomic-embed-text:latest',
    ]);
    expect(
      await BridgeKnowledgeClient(meaningServer: server).meaningOffer(),
      KnowledgeMeaningModel(baseUrl: server, model: 'nomic-embed-text:latest'),
    );
    expect(
      meaningModelIn(<String>['nomic-embed-text', 'bge-m3:latest']),
      'bge-m3:latest',
      reason: 'the one that was measured comes first',
    );
  });

  test('a computer without Ollama offers nothing and says nothing', () async {
    final String silent = await _ollama('no list');
    expect(await ollamaModels(silent), isEmpty);
    expect(await ollamaModels('http://127.0.0.1:1'), isEmpty);
    expect(meaningModelIn(<String>['qwen3:4b']), isNull);
  });

  test('what is kept names no file and no folder', () async {
    const KnowledgeMeaningModel model = KnowledgeMeaningModel(
      baseUrl: 'http://127.0.0.1:11434',
      model: 'bge-m3',
    );
    final String text = const KnowledgeMemory(
      stopped: true,
      meaning: model,
    ).encode();
    expect((jsonDecode(text) as Map<String, Object?>).keys, <String>{
      'stopped',
      'meaningServer',
      'meaningModel',
    });
    final KnowledgeMemory again = KnowledgeMemory.decode(text);
    expect((again.stopped, again.meaning), (true, model));
    expect(KnowledgeMemory.decode('[]').meaning, isNull);
  });

  test(
    'a settings file that cannot be read or written stops nothing',
    () async {
      final KnowledgeMemoryStore broken = KnowledgeMemoryStore(_Broken());
      expect((await broken.load()).stopped, isFalse);
      await broken.save(const KnowledgeMemory(stopped: true));
      final KnowledgeMemoryStore torn = KnowledgeMemoryStore(
        FakeTextStore('{'),
      );
      expect((await torn.load()).stopped, isFalse);
    },
  );

  test('the room a search needs follows the kinds of files', () {
    final int papers = roomNeeded(<KnowledgeCount>[count(1, bytes: 100000000)]);
    final int letters = roomNeeded(<KnowledgeCount>[
      count(1, kind: KnowledgeFileKind.text, bytes: 100000000),
    ]);
    expect(papers, lessThan(100000000), reason: 'a PDF is mostly no text');
    expect(letters, greaterThan(100000000));
    expect(
      roomNeeded(<KnowledgeCount>[
        count(9, kind: KnowledgeFileKind.film, state: KnowledgeFileState.later),
      ]),
      lessThan(2000000),
      reason: 'what is not read takes no room',
    );
    expect(
      roomNeeded(<KnowledgeCount>[count(1)], meaning: true),
      greaterThan(roomNeeded(<KnowledgeCount>[count(1)])),
    );
  });
}
