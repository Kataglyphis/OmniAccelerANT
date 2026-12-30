import 'dart:async';

import 'package:flutter/foundation.dart';

import 'package:omni_accelerant/src/knowledge/knowledge_client.dart';
import 'package:omni_accelerant/src/knowledge/knowledge_figures.dart';
import 'package:omni_accelerant/src/knowledge/knowledge_memory.dart';
import 'package:omni_accelerant/src/rust/api/knowledge.dart';
import 'package:omni_accelerant/src/storage/text_store.dart';

/// A source to count; [acceptMissing] believes that what is not found any more is really gone.
typedef _Look = ({int id, bool acceptMissing});

const KnowledgeFailure _internal = KnowledgeFailure(
  kind: KnowledgeFailureKind.internal,
);

/// Reads the user's folders in the background, one job after the other, whichever page is open.
class KnowledgeController extends ChangeNotifier {
  KnowledgeController({
    required this.client,
    required this.memory,
    this.exitPatience = const Duration(seconds: 12),
    this.tryAgainAfter = const Duration(minutes: 3),
    DateTime Function()? now,
  }) : _now = now ?? DateTime.now;

  /// The app's one reader, so a job outlives the page that began it.
  static final KnowledgeController instance = KnowledgeController(
    client: BridgeKnowledgeClient(),
    memory: KnowledgeMemoryStore(appTextStore('own_files')),
  );

  final KnowledgeClient client;
  final KnowledgeMemoryStore memory;

  /// How long an exit waits for the files that are open; one that hangs must not keep the app from closing.
  final Duration exitPatience;

  /// When the files that a reading left alone get another try; the core lets one rest for two minutes after a change.
  final Duration tryAgainAfter;
  final DateTime Function() _now;

  /// How old a count may be before the next start of the app looks for new files by itself.
  static const Duration lookEvery = Duration(days: 1);

  /// False until the first answer about what is there.
  bool get known => _known;
  bool _known = false;

  List<KnowledgeSource> get sources => _sources;
  List<KnowledgeSource> _sources = const <KnowledgeSource>[];

  /// The running job, or how the last one ended.
  KnowledgeJob? get job => _job;
  KnowledgeJob? _job;
  bool get working => _watching != null;

  /// Why the last thing the person wanted, or the reading itself, did not work.
  KnowledgeFailure? get failure => _failure;
  KnowledgeFailure? _failure;

  /// Why the search by meaning cannot go on; the words still work.
  KnowledgeFailure? get meaningFailure => _meaningFailure;
  KnowledgeFailure? _meaningFailure;

  KnowledgeMeaning? get meaning => _meaning;
  KnowledgeMeaning? _meaning;
  bool get meaningOn => _kept.meaning != null;

  /// The model for the search by meaning that this computer offers.
  KnowledgeMeaningModel? get offer => _offer;
  KnowledgeMeaningModel? _offer;

  int? get freeBytes => _freeBytes;
  int? _freeBytes;

  /// The sources whose folder cannot be reached just now.
  Set<int> get away => <int>{..._unseen, ...?_job?.missing};
  final Set<int> _unseen = <int>{};

  /// How many folders in this source the last count of this run could not open; their files are in no figure.
  int shutIn(int id) => _shut[id] ?? 0;
  final Map<int, int> _shut = <int, int>{};

  /// Whether the running reading asks for this source's folder again by itself; a count does not.
  bool waitsFor(int id) => working && (_job?.missing.contains(id) ?? false);

  /// Whether the person ended the reading and has not asked for it again.
  bool get stopped => _kept.stopped;
  KnowledgeMemory _kept = const KnowledgeMemory();

  /// The search answers as soon as one file was read.
  bool get canAsk =>
      _sources.filesIn(KnowledgeFileState.read) > 0 ||
      (_job?.job == KnowledgeJobKind.read && _job!.handled > 0);

  /// How many files the last reading left alone, because they are brand new or do not open.
  int get leftAlone => _leftAlone;
  int _leftAlone = 0;

  /// Whether those get another try by themselves.
  bool get triesAgain => _again != null;
  Timer? _again;

  /// How many files waited when the last such try was planned.
  int? _leftBefore;

  bool _opened = false;
  Future<void>? _resuming;
  bool _closed = false;

  StreamSubscription<KnowledgeJob>? _watching;
  Completer<void>? _idle;

  /// What is still to do: the looks first, for a person waits for their count.
  final List<_Look> _looks = <_Look>[];
  bool _read = false;
  bool _understand = false;

  /// The look that runs, for one that has to be done again.
  _Look? _looking;

  /// The running job was only stopped to let something else through.
  bool _yielding = false;

  /// Nothing starts while the index is opened anew.
  bool _held = false;
  bool _paused = false;

  /// At the start of the app: goes on where the last run ended, and makes no index when no folder was ever chosen.
  Future<void> resume() => _resuming ??= _resume();

  Future<void> _resume() async {
    await _guard(() async {
      if (!await client.started()) return;
      await _open();
      if (!stopped) _looks.addAll(_sources.where(_isDue).map(_lookAt));
      _read = _understand = true;
      await _next();
    });
    _known = true;
    _tell();
  }

  bool _isDue(KnowledgeSource source) {
    final double? looked = source.lookedAtMs;
    if (looked == null) return source.doubt == null;
    final DateTime due = _now().subtract(lookEvery);
    return source.approved && looked < due.millisecondsSinceEpoch;
  }

  static _Look _lookAt(KnowledgeSource source) =>
      (id: source.id, acceptMissing: false);

  /// When the page comes: what is there, how much room is left, and whether this computer offers a model for meaning.
  Future<void> show() async {
    await resume();
    if (_opened) await _guard(_refresh, keeps: true);
    _offer = await client.meaningOffer();
    _tell();
  }

  Future<void> _open() async {
    if (_opened) return;
    _kept = await memory.load();
    await client.open(meaning: _kept.meaning);
    _opened = true;
    await _refresh();
  }

  Future<void> _refresh() async {
    _sources = await client.sources();
    _meaning = await client.meaning();
    _freeBytes = await client.freeBytes();
    _tell();
  }

  void _tell() {
    if (!_closed) notifyListeners();
  }

  /// Runs what the person asked for and returns its refusal. Unless the caller shows it ([quiet]) it becomes [failure];
  /// [keeps] leaves an older one there.
  Future<KnowledgeFailure?> _guard(
    Future<void> Function() action, {
    bool quiet = false,
    bool keeps = false,
  }) async {
    if (!keeps) _failure = null;
    KnowledgeFailure? refusal;
    try {
      await action();
    } on KnowledgeFailure catch (failure) {
      refusal = failure;
    } on Object {
      // Its own words may hold a path, so nobody sees them.
      refusal = _internal;
    }
    if (!quiet && refusal != null) _failure = refusal;
    _tell();
    return refusal;
  }

  /// Adds the folder [root] and counts what is in it. The caller shows a refusal beside its field.
  Future<KnowledgeFailure?> add(String root) => _guard(quiet: true, () async {
    await _open();
    final int id = await _addSource(root);
    await _refresh();
    await _look((id: id, acceptMissing: false));
  });

  /// Two folders called "Documents" are no reason to ask a person for a name.
  Future<int> _addSource(String root) async {
    try {
      return await client.addSource(root);
    } on KnowledgeFailure catch (refusal) {
      if (refusal.kind != KnowledgeFailureKind.nameTaken) rethrow;
    }
    final Set<String> taken = <String>{
      for (final KnowledgeSource source in _sources) source.name.toLowerCase(),
    };
    int number = 2;
    while (taken.contains('${nameOf(root)} $number'.toLowerCase())) {
      number++;
    }
    return client.addSource(root, name: '${nameOf(root)} $number');
  }

  Future<KnowledgeFailure?> lookAgain(int id, {bool acceptMissing = false}) =>
      _guard(() => _look((id: id, acceptMissing: acceptMissing)));

  Future<void> _look(_Look look) async {
    _looks.add(look);
    // A reading can take days, so it makes room for a count and goes on after it.
    if (working && _job?.job != KnowledgeJobKind.look) {
      _yielding = true;
      client.stop();
    }
    await _next();
  }

  /// The person saw the count and wants the source read.
  Future<KnowledgeFailure?> approve(
    int id, {
    required List<String> skip,
    required List<String> apart,
  }) => _guard(() async {
    await client.approve(id, skip: skip, apart: apart);
    await _refresh();
    await _goOn();
  });

  /// The caller shows a refusal beside its field.
  Future<KnowledgeFailure?> rename(int id, String name) =>
      _guard(quiet: true, () async {
        await client.renameSource(id, name);
        await _refresh();
      });

  Future<KnowledgeFailure?> remove(int id) => _guard(() async {
    _looks.removeWhere((_Look look) => look.id == id);
    if (_looking?.id == id) _looking = null;
    _unseen.remove(id);
    await client.removeSource(id);
    await _refresh();
  });

  void pause({required bool paused}) {
    _paused = paused;
    client.pause(paused: paused);
  }

  /// Ends the running job. A reading then waits for [goOn], also after a restart; a count for [lookAgain].
  Future<void> stop() async {
    if (_job?.job == KnowledgeJobKind.look) {
      _looks.clear();
      client.stop();
    } else {
      client.stop();
      _dropTry();
      await _keep(KnowledgeMemory(stopped: true, meaning: _kept.meaning));
    }
  }

  /// Goes on after a stop or a failure, that of the opening included.
  Future<KnowledgeFailure?> goOn() => _guard(() async {
    await _open();
    if (_leftAlone > 0) _lookAtLeft();
    await _goOn();
  });

  Future<void> _goOn() async {
    _paused = false;
    _dropTry();
    _meaningFailure = null;
    _read = _understand = true;
    await _keep(KnowledgeMemory(meaning: _kept.meaning));
    await _next();
  }

  /// Plans another try for the files that were left alone. Each one after the first must have read something, or a file
  /// that never opens would keep the computer busy.
  void _planTry() {
    final int left = _sources.toRead;
    if (_leftAlone == 0 || left >= (_leftBefore ?? left + 1)) return;
    _leftBefore = left;
    _again?.cancel();
    _again = Timer(tryAgainAfter, () {
      _again = null;
      _lookAtLeft();
      _read = true;
      unawaited(_guard(_next, keeps: true));
    });
  }

  void _dropTry() {
    _again?.cancel();
    _again = null;
    _leftBefore = null;
  }

  /// Counted again before they are read: a file that was still growing has another size now.
  void _lookAtLeft() => _looks.addAll(
    _sources
        .where((KnowledgeSource source) => <KnowledgeSource>[source].toRead > 0)
        .map(_lookAt),
  );

  Future<void> _keep(KnowledgeMemory memory) {
    _kept = memory;
    _tell();
    return this.memory.save(memory);
  }

  /// Turns the search by meaning on, with the model this computer offers, or off.
  Future<KnowledgeFailure?> setMeaning({required bool on}) => _guard(() async {
    final KnowledgeMeaningModel? model = on ? _offer : null;
    if (on && model == null) return;
    _held = true;
    try {
      await _rests();
      await client.open(meaning: model);
      _meaningFailure = null;
      await _keep(KnowledgeMemory(stopped: stopped, meaning: model));
      await _refresh();
      _understand = true;
    } finally {
      _held = false;
    }
    await _next();
  });

  /// Ends the running job and waits until it has.
  Future<void> _rests() async {
    if (!working) return;
    _yielding = true;
    client.stop();
    await _idle?.future;
  }

  /// At the end of the app: what is being read is finished, so no file counts as the one that ended the app.
  Future<void> close() async {
    _closed = true;
    _dropTry();
    if (!_opened) return;
    client
      ..askStop()
      ..stop();
    // Erasing what was taken out is a job too, and nobody here started that one.
    final Future<void> end = _idle?.future ?? client.watch().drain<void>();
    try {
      await end.timeout(exitPatience);
    } on Object {
      // A file that hangs, or a job that failed: the app ends all the same.
    }
  }

  Future<void> _next() async {
    if (_closed || _held || working) return;
    final Future<void> Function()? start = _pick();
    if (start == null) return;
    try {
      await start();
      _began();
    } on KnowledgeFailure catch (refusal) {
      // Another job runs, such as one from before a hot restart; this one gets its turn at that one's end.
      if (refusal.kind != KnowledgeFailureKind.jobRunning) {
        _began();
        rethrow;
      }
    }
    _watch();
  }

  Future<void> Function()? _pick() {
    if (_looks.firstOrNull case (:final int id, :final bool acceptMissing)) {
      return () => client.look(id, acceptMissing: acceptMissing);
    }
    if (stopped) return null;
    if (_readNext) return client.read;
    if (_understand && _waitsForMeaning) {
      return () => client.understand(
        again: _meaning!.state == KnowledgeMeaningState.otherModel,
      );
    }
    return null;
  }

  bool get _readNext => _read && _sources.toRead > 0;

  bool get _waitsForMeaning => switch (_meaning?.state) {
    KnowledgeMeaningState.making || KnowledgeMeaningState.otherModel => true,
    _ => false,
  };

  /// Takes the job that [_pick] chose off the list. What is wished for meanwhile counts as new.
  void _began() {
    if (_looks.isNotEmpty) {
      _looking = _looks.removeAt(0);
    } else if (_readNext) {
      _read = false;
      _leftAlone = 0;
    } else {
      _understand = false;
    }
  }

  void _watch() {
    _idle = Completer<void>();
    Iterable<int> missed = const <int>[];
    _watching = client.watch().listen(
      (KnowledgeJob job) {
        if (job.state
            case KnowledgeJobState.running || KnowledgeJobState.done) {
          missed.where((int id) => !job.missing.contains(id)).forEach(_isBack);
        }
        missed = job.missing;
        _job = job;
        _tell();
      },
      onError: (Object _) {},
      onDone: () => unawaited(_ended()),
    );
    // A paused reading that made room for a count goes on paused.
    if (_paused) client.pause(paused: true);
    _tell();
  }

  /// The reading found the folder of [id] again, so a count that missed it gets its turn after all.
  void _isBack(int id) {
    if (_unseen.remove(id)) _looks.add((id: id, acceptMissing: false));
  }

  Future<void> _ended() async {
    _watching = null;
    _idle?.complete();
    _idle = null;
    if (_job case final KnowledgeJob job) _settle(job);
    _looking = null;
    _yielding = false;
    if (_closed) return;
    await _guard(keeps: true, () async {
      await _refresh();
      if (_job?.job == KnowledgeJobKind.read) _planTry();
      await _next();
    });
  }

  /// What the end of [job] leaves to do.
  void _settle(KnowledgeJob job) {
    final KnowledgeFailure? refusal = job.state == KnowledgeJobState.failed
        ? job.failure ?? _internal
        : null;
    switch (job.job) {
      case KnowledgeJobKind.look:
        _settleLook(job, refusal);
      case KnowledgeJobKind.read:
        _read |= _yielding;
        _leftAlone = job.state == KnowledgeJobState.done ? job.leftWaiting : 0;
        // The passages of what was read wait for their meaning now.
        _understand = true;
        _failure = refusal ?? _failure;
      case KnowledgeJobKind.understand:
        _understand |= _yielding;
        _meaningFailure = refusal;
      case KnowledgeJobKind.tidy:
        _failure = refusal ?? _failure;
    }
  }

  void _settleLook(KnowledgeJob job, KnowledgeFailure? refusal) {
    final int? id = job.source;
    if (job.state == KnowledgeJobState.done) {
      _unseen.remove(id);
      if (id != null) _shut[id] = job.unreadableFolders;
      _read = _understand = true;
      return;
    }
    switch (refusal?.kind) {
      case KnowledgeFailureKind.sourceChanged:
        // It was renamed meanwhile, or taken out, and then nobody looks for it any more.
        if (_looking case final _Look look) _looks.insert(0, look);
      case KnowledgeFailureKind.folderMissing when id != null:
        // Unplugged or asleep, which is no fault: the folder's own line says it.
        _unseen.add(id);
      case _:
        _failure = refusal ?? _failure;
    }
  }
}
