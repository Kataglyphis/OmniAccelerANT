import 'package:anthology/Media/Files/file_actions.dart';

import 'package:omni_accelerant/src/knowledge/knowledge_host_stub.dart'
    if (dart.library.io) 'package:omni_accelerant/src/knowledge/knowledge_host_io.dart'
    as host;
import 'package:omni_accelerant/src/rust/api/knowledge.dart';
import 'package:omni_accelerant/src/rust/api/text.dart';

/// The user's own files as the page sees them, whoever reads them: the core on this computer, later a server at home. Its
/// types are plain data, which the browser build has too. Each refusal is a [KnowledgeFailure].
abstract interface class KnowledgeClient {
  /// Whether an index is there already; asking makes none.
  Future<bool> started();

  /// Comes before every other call; [meaning] turns the search by meaning on.
  Future<void> open({KnowledgeMeaningModel? meaning});

  Future<List<KnowledgeSource>> sources();

  /// Adds the folder [root], under its own name when [name] is empty; nothing in it is opened before [approve].
  Future<int> addSource(String root, {String name = ''});

  Future<void> renameSource(int id, String name);

  /// Forgets what was read from the source; its folder stays as it is.
  Future<void> removeSource(int id);

  /// The folders right below [below], as the last look saw them, without those left out.
  Future<List<KnowledgeFolder>> folders(int id, {String below = ''});

  Future<void> approve(
    int id, {
    required List<String> skip,
    required List<String> apart,
  });

  Future<void> look(int id, {bool acceptMissing = false});

  Future<void> read();

  Future<void> understand({bool again = false});

  /// How many pages are only pictures, and wait for [readScans].
  Future<int> scansWaiting();

  /// Reads them with the model in [modelDir].
  Future<void> readScans(String modelDir);

  /// The running job from its present state to its end; without one only how the last one ended.
  Stream<KnowledgeJob> watch();

  void pause({required bool paused});

  /// Ends the running job soon; [watch] closes when it has ended.
  void stop();

  Future<List<KnowledgeUnread>> unread(int id);

  Future<List<KnowledgeFile>> unreadFiles(
    int id,
    KnowledgeUnreadReason reason, {
    required int most,
  });

  Stream<KnowledgeEvent> ask(KnowledgeQuestion question, TextSource model);

  /// A page that goes away calls it too, or the reading waits for an answer that nobody sees.
  void askStop();

  /// Opens the file where that is safe, and its folder otherwise.
  Future<void> show(int file);

  Future<KnowledgeMeaning> meaning();

  /// The model that would answer, or why it would be refused; no word of a question is sent.
  Future<KnowledgeModel> model(TextSource model);

  /// The room left on the disk of the index; null when nobody knows.
  Future<int?> freeBytes();

  /// A model for the search by meaning that Ollama on this computer offers; null without one.
  Future<KnowledgeMeaningModel?> meaningOffer();
}

/// The models for the search by meaning that the core knows how to ask, the one that was measured first.
const List<String> meaningModels = <String>[
  'bge-m3',
  'qwen3-embedding',
  'embeddinggemma',
  'snowflake-arctic-embed2',
  'nomic-embed-text',
  'mxbai-embed-large',
];

/// The first of [meaningModels] among the names a server lists, as the server spells it.
String? meaningModelIn(Iterable<String> offered) {
  for (final String known in meaningModels) {
    for (final String name in offered) {
      if (name.split(':').first == known) return name;
    }
  }
  return null;
}

final RegExp _slash = RegExp(r'[\\/]');

/// The last part of [path], whichever slash the system writes.
String nameOf(String path) => path
    .split(_slash)
    .lastWhere((String part) => part.isNotEmpty, orElse: () => path);

/// The folder that holds [path], with its slash at the end: without it a drive such as `E:` is no folder.
String folderOf(String path) => path.substring(0, path.lastIndexOf(_slash) + 1);

/// OxidANT's index in this process, in the app's own data folder.
class BridgeKnowledgeClient implements KnowledgeClient {
  BridgeKnowledgeClient({
    Future<String> Function()? dir,
    this._files,
    this.meaningServer = 'http://127.0.0.1:11434',
  }) : _dir = dir ?? host.knowledgeDir;

  final Future<String> Function() _dir;
  final FileActions? _files;

  /// Where Ollama listens unless somebody moved it.
  final String meaningServer;

  @override
  Future<bool> started() async => host.folderExists(await _dir());

  @override
  Future<void> open({KnowledgeMeaningModel? meaning}) async =>
      knowledgeOpen(dir: await _dir(), meaning: meaning);

  @override
  Future<List<KnowledgeSource>> sources() => knowledgeSources();

  @override
  Future<int> addSource(String root, {String name = ''}) =>
      knowledgeAddSource(root: root, name: name);

  @override
  Future<void> renameSource(int id, String name) =>
      knowledgeRenameSource(id: id, name: name);

  @override
  Future<void> removeSource(int id) => knowledgeRemoveSource(id: id);

  @override
  Future<List<KnowledgeFolder>> folders(int id, {String below = ''}) =>
      knowledgeFolders(id: id, below: below);

  @override
  Future<void> approve(
    int id, {
    required List<String> skip,
    required List<String> apart,
  }) => knowledgeApprove(id: id, skip: skip, apart: apart);

  @override
  Future<void> look(int id, {bool acceptMissing = false}) =>
      knowledgeLook(id: id, acceptMissing: acceptMissing);

  @override
  Future<void> read() => knowledgeRead();

  @override
  Future<void> understand({bool again = false}) =>
      knowledgeUnderstand(again: again);

  @override
  Future<int> scansWaiting() => knowledgeScansWaiting();

  @override
  Future<void> readScans(String modelDir) =>
      knowledgeReadScans(modelDir: modelDir);

  @override
  Stream<KnowledgeJob> watch() => knowledgeWatch();

  @override
  void pause({required bool paused}) => knowledgePause(paused: paused);

  @override
  void stop() => knowledgeStop();

  @override
  Future<List<KnowledgeUnread>> unread(int id) => knowledgeUnread(id: id);

  @override
  Future<List<KnowledgeFile>> unreadFiles(
    int id,
    KnowledgeUnreadReason reason, {
    required int most,
  }) => knowledgeUnreadFiles(id: id, reason: reason, most: most);

  @override
  Stream<KnowledgeEvent> ask(KnowledgeQuestion question, TextSource model) =>
      knowledgeAsk(question: question, model: model);

  @override
  void askStop() => knowledgeAskStop();

  @override
  Future<void> show(int file) async {
    // Asked again: the file may have become another one since the answer.
    final KnowledgeFile now = await knowledgeFile(id: file);
    final String folder = folderOf(now.fullPath);
    final String path = now.mayOpen ? now.fullPath : folder;
    try {
      await (_files ?? defaultFileActions).openPath(path);
    } on Object {
      if (!await host.isThere(folder)) {
        throw const KnowledgeFailure(kind: KnowledgeFailureKind.folderMissing);
      }
      if (!await host.isThere(path)) {
        throw const KnowledgeFailure(kind: KnowledgeFailureKind.noSuchFile);
      }
      rethrow;
    }
  }

  @override
  Future<KnowledgeMeaning> meaning() => knowledgeMeaning();

  @override
  Future<KnowledgeModel> model(TextSource model) =>
      knowledgeModel(model: model);

  @override
  Future<int?> freeBytes() async => host.freeBytes(await _dir());

  @override
  Future<KnowledgeMeaningModel?> meaningOffer() async {
    final String? name = meaningModelIn(await host.ollamaModels(meaningServer));
    return name == null
        ? null
        : KnowledgeMeaningModel(baseUrl: meaningServer, model: name);
  }
}
