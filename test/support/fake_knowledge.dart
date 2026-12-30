import 'dart:async';
import 'dart:typed_data';

import 'package:omni_accelerant/src/knowledge/knowledge_client.dart';
import 'package:omni_accelerant/src/rust/api/knowledge.dart';
import 'package:omni_accelerant/src/rust/api/text.dart';
import 'package:omni_accelerant/src/storage/text_store.dart';

/// A count of [files] of one kind and state.
KnowledgeCount count(
  int files, {
  KnowledgeFileKind kind = KnowledgeFileKind.pdf,
  KnowledgeFileState state = KnowledgeFileState.waiting,
  int bytes = 34000000,
}) => KnowledgeCount(
  kind: kind,
  state: state,
  files: files,
  bytes: BigInt.from(bytes),
);

/// The user's folder `Papers`, counted and not read yet unless a test says more.
KnowledgeSource folder({
  int id = 1,
  String name = 'Papers',
  bool approved = false,
  bool looked = true,
  DateTime? lookedAt,
  List<String> skip = const <String>[],
  List<String> apart = const <String>[],
  List<String> crowded = const <String>[],
  KnowledgeDoubt? doubt,
  List<KnowledgeCount>? counts,
}) => KnowledgeSource(
  id: id,
  name: name,
  root: '/home/me/$name',
  skip: skip,
  apart: apart,
  approved: approved,
  lookedAtMs: looked
      ? (lookedAt ?? DateTime(2026, 12, 30, 9)).millisecondsSinceEpoch
            .toDouble()
      : null,
  crowded: crowded,
  doubt: doubt,
  counts: counts ?? <KnowledgeCount>[count(120)],
);

/// The same folder with some of it read.
KnowledgeSource readFolder({
  int id = 1,
  String name = 'Papers',
  int read = 100,
  int waiting = 0,
  DateTime? lookedAt,
  KnowledgeDoubt? doubt,
}) => folder(
  id: id,
  name: name,
  approved: true,
  lookedAt: lookedAt,
  doubt: doubt,
  counts: <KnowledgeCount>[
    count(read, state: KnowledgeFileState.read),
    if (waiting > 0) count(waiting),
  ],
);

KnowledgeFile file(
  int id, {
  String path = 'insurance/car.pdf',
  KnowledgeFileKind kind = KnowledgeFileKind.pdf,
  KnowledgeFileState state = KnowledgeFileState.read,
  bool mayOpen = true,
}) => KnowledgeFile(
  id: id,
  source: 'Papers',
  path: path,
  fullPath: '/home/me/Papers/$path',
  kind: kind,
  state: state,
  bytes: BigInt.from(2000),
  modifiedMs: DateTime(2024, 3, 12).millisecondsSinceEpoch.toDouble(),
  mayOpen: mayOpen,
);

KnowledgePlace place(
  int id, {
  String path = 'insurance/car.pdf',
  int? page = 3,
  String excerpt = 'The contract ends on 31 May 2025.',
  int also = 0,
  bool mayOpen = true,
}) => KnowledgePlace(
  file: file(id, path: path, mayOpen: mayOpen),
  page: page,
  content: id,
  passage: 0,
  excerpt: excerpt,
  also: also,
);

KnowledgeFound found({
  List<KnowledgePlace> places = const <KnowledgePlace>[],
  List<KnowledgeFile> byName = const <KnowledgeFile>[],
  List<KnowledgeFile> withheld = const <KnowledgeFile>[],
  KnowledgeFailure? wordsOnly,
  bool preliminary = false,
}) => KnowledgeFound(
  places: places,
  byName: byName,
  withheld: withheld,
  wordsOnly: wordsOnly,
  preliminary: preliminary,
);

KnowledgeEvent sourcesEvent(KnowledgeFound found) => KnowledgeEvent(
  kind: KnowledgeEventKind.sources,
  found: found,
  cited: Uint32List(0),
  shown: 0,
);

KnowledgeEvent pieceEvent(String text) => KnowledgeEvent(
  kind: KnowledgeEventKind.piece,
  text: text,
  cited: Uint32List(0),
  shown: 0,
);

KnowledgeEvent doneEvent({
  List<int> cited = const <int>[1],
  int shown = 1,
  TextFinishReason finish = TextFinishReason.stop,
}) => KnowledgeEvent(
  kind: KnowledgeEventKind.done,
  cited: Uint32List.fromList(cited),
  shown: shown,
  finishReason: finish,
);

KnowledgeEvent failedEvent(KnowledgeFailure failure) => KnowledgeEvent(
  kind: KnowledgeEventKind.failed,
  cited: Uint32List(0),
  shown: 0,
  failure: failure,
);

KnowledgeFailure refusal(KnowledgeFailureKind kind, {int? source}) =>
    KnowledgeFailure(kind: kind, source: source);

/// An index without files: a test sets what it holds, lets its jobs go on with [tell] and ends them with [end].
class FakeKnowledge implements KnowledgeClient {
  FakeKnowledge({this.begun = false, List<KnowledgeSource>? holds})
    : held = holds ?? <KnowledgeSource>[];

  /// Whether an index is there from an earlier run.
  bool begun;
  List<KnowledgeSource> held;

  /// Every call that changes something or starts a job, in its order.
  final List<String> calls = <String>[];

  /// Answers a call, named as in [calls], with a refusal; taken out once it was used.
  final Map<String, KnowledgeFailure> refuses = <String, KnowledgeFailure>{};

  KnowledgeMeaning meaningNow = const KnowledgeMeaning(
    state: KnowledgeMeaningState.off,
    passages: 0,
    understood: 0,
    failed: 0,
  );
  KnowledgeMeaningModel? offered;
  KnowledgeFailure? modelRefusal;
  int? free = 300000000000;
  List<KnowledgeFolder> below = const <KnowledgeFolder>[];
  List<KnowledgeUnread> notRead = const <KnowledgeUnread>[];
  List<KnowledgeFile> notReadFiles = const <KnowledgeFile>[];
  Object? showFails;
  Object? foldersFail;
  Object? notReadFilesFail;

  /// Holds back the answer about what is there.
  Completer<void>? startedWaits;

  KnowledgeJob? _job;
  StreamController<KnowledgeJob>? _running;
  StreamController<KnowledgeEvent>? answer;
  final List<KnowledgeQuestion> questions = <KnowledgeQuestion>[];
  final List<TextSource> asked = <TextSource>[];

  /// The kind of the running job; null without one.
  KnowledgeJobKind? get running => _running == null ? null : _job!.job;

  void _call(String name) {
    calls.add(name);
    final KnowledgeFailure? refusal = refuses.remove(name.split(' ').first);
    if (refusal != null) throw refusal;
  }

  void _start(KnowledgeJobKind kind, [int? source]) {
    if (_running != null) throw refusal(KnowledgeFailureKind.jobRunning);
    _job = _state(kind, KnowledgeJobState.running, source: source);
    _running = StreamController<KnowledgeJob>.broadcast();
  }

  KnowledgeJob _state(
    KnowledgeJobKind kind,
    KnowledgeJobState state, {
    int? source,
    int handled = 0,
    int? total,
    int? secondsLeft,
    List<int> missing = const <int>[],
    int leftWaiting = 0,
    int unreadableFolders = 0,
    KnowledgeFailure? failure,
  }) => KnowledgeJob(
    job: kind,
    source: source,
    state: state,
    handled: handled,
    total: total,
    secondsLeft: secondsLeft,
    missing: Uint32List.fromList(missing),
    leftWaiting: leftWaiting,
    unreadableFolders: unreadableFolders,
    failure: failure,
  );

  /// The running job as it is now.
  void tell({
    KnowledgeJobState state = KnowledgeJobState.running,
    int handled = 0,
    int? total,
    int? secondsLeft,
    List<int> missing = const <int>[],
  }) => _running!.add(
    _job = _state(
      _job!.job,
      state,
      source: _job!.source,
      handled: handled,
      total: total,
      secondsLeft: secondsLeft,
      missing: missing,
    ),
  );

  /// The running job ends; [holds] is what the index holds then.
  Future<void> end({
    KnowledgeJobState state = KnowledgeJobState.done,
    KnowledgeFailure? failure,
    List<KnowledgeSource>? holds,
    int leftWaiting = 0,
    int unreadableFolders = 0,
  }) async {
    held = holds ?? held;
    final StreamController<KnowledgeJob> ending = _running!;
    _running = null;
    ending.add(
      _job = _state(
        _job!.job,
        state,
        source: _job!.source,
        leftWaiting: leftWaiting,
        unreadableFolders: unreadableFolders,
        failure: failure,
      ),
    );
    await ending.close();
  }

  @override
  Future<bool> started() async {
    await startedWaits?.future;
    return begun;
  }

  @override
  Future<void> open({KnowledgeMeaningModel? meaning}) async {
    _call(meaning == null ? 'open' : 'open ${meaning.model}');
    begun = true;
    meaningNow = KnowledgeMeaning(
      state: meaning == null
          ? KnowledgeMeaningState.off
          : KnowledgeMeaningState.making,
      model: meaning?.model,
      passages: 10,
      understood: 0,
      failed: 0,
    );
  }

  @override
  Future<List<KnowledgeSource>> sources() async =>
      List<KnowledgeSource>.of(held);

  @override
  Future<int> addSource(String root, {String name = ''}) async {
    _call(name.isEmpty ? 'add $root' : 'add $root as $name');
    final int id = held.length + 1;
    held = <KnowledgeSource>[
      ...held,
      folder(
        id: id,
        name: name.isEmpty ? nameOf(root) : name,
        looked: false,
        counts: const <KnowledgeCount>[],
      ),
    ];
    return id;
  }

  @override
  Future<void> renameSource(int id, String name) async =>
      _call('rename $id $name');

  @override
  Future<void> removeSource(int id) async {
    _call('remove $id');
    held = <KnowledgeSource>[...held.where((s) => s.id != id)];
  }

  @override
  Future<List<KnowledgeFolder>> folders(int id, {String below = ''}) async {
    if (foldersFail case final Object error) throw error;
    return this.below;
  }

  @override
  Future<void> approve(
    int id, {
    required List<String> skip,
    required List<String> apart,
  }) async {
    _call('approve $id skip $skip apart $apart');
    held = <KnowledgeSource>[
      for (final KnowledgeSource source in held)
        source.id == id
            ? folder(
                id: id,
                name: source.name,
                approved: true,
                skip: skip,
                apart: apart,
                counts: source.counts,
              )
            : source,
    ];
  }

  @override
  Future<void> look(int id, {bool acceptMissing = false}) async {
    _call(acceptMissing ? 'look $id accept' : 'look $id');
    _start(KnowledgeJobKind.look, id);
  }

  @override
  Future<void> read() async {
    _call('read');
    _start(KnowledgeJobKind.read);
  }

  @override
  Future<void> understand({bool again = false}) async {
    _call(again ? 'understand again' : 'understand');
    _start(KnowledgeJobKind.understand);
  }

  @override
  Stream<KnowledgeJob> watch() async* {
    final StreamController<KnowledgeJob>? job = _running;
    if (_job case final KnowledgeJob now) yield now;
    if (job != null) yield* job.stream;
  }

  @override
  void pause({required bool paused}) => calls.add(paused ? 'pause' : 'unpause');

  @override
  void stop() => calls.add('stop');

  @override
  Future<List<KnowledgeUnread>> unread(int id) async => notRead;

  @override
  Future<List<KnowledgeFile>> unreadFiles(
    int id,
    KnowledgeUnreadReason reason, {
    required int most,
  }) async {
    if (notReadFilesFail case final Object error) throw error;
    return notReadFiles;
  }

  @override
  Stream<KnowledgeEvent> ask(KnowledgeQuestion question, TextSource model) {
    questions.add(question);
    asked.add(model);
    return (answer = StreamController<KnowledgeEvent>()).stream;
  }

  @override
  void askStop() => calls.add('askStop');

  @override
  Future<void> show(int file) async {
    calls.add('show $file');
    if (showFails case final Object error) throw error;
  }

  @override
  Future<KnowledgeMeaning> meaning() async => meaningNow;

  @override
  Future<KnowledgeModel> model(TextSource model) async {
    if (modelRefusal case final KnowledgeFailure refusal) throw refusal;
    return const KnowledgeModel(name: 'Qwen3', inProcess: true);
  }

  @override
  Future<int?> freeBytes() async => free;

  @override
  Future<KnowledgeMeaningModel?> meaningOffer() async => offered;
}

/// What the app keeps between two starts, in memory.
class FakeTextStore implements TextStore {
  FakeTextStore([this.saved]);

  String? saved;

  @override
  Future<String?> read() async => saved;

  @override
  Future<void> write(String text) async => saved = text;
}
