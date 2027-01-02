import 'dart:async';

import 'package:flutter/foundation.dart';

import 'package:omni_accelerant/Pages/AiPlaygroundPage/native_model_store.dart';
import 'package:omni_accelerant/src/knowledge/knowledge_client.dart';
import 'package:omni_accelerant/src/knowledge/knowledge_figures.dart';
import 'package:omni_accelerant/src/knowledge/knowledge_memory.dart';
import 'package:omni_accelerant/src/knowledge/meaning_model.dart';
import 'package:omni_accelerant/src/knowledge/model_switch.dart';
import 'package:omni_accelerant/src/rust/api/knowledge.dart';
import 'package:omni_accelerant/src/rust/api/text.dart' show TextFailureKind;
import 'package:omni_accelerant/src/storage/text_store.dart';

/// A source to count; [acceptMissing] believes that what is not found any more is really gone.
typedef _Look = ({int id, bool acceptMissing});

/// A folder that the person wants added; without a [refusal] the index still works on it.
typedef KnowledgeAdding = ({String root, KnowledgeFailure? refusal});

const KnowledgeFailure _internal = KnowledgeFailure(
  kind: KnowledgeFailureKind.internal,
);

/// Reads the user's folders in the background, one job after the other, whichever page is open.
class KnowledgeController extends ChangeNotifier implements ModelSwitchOwner {
  KnowledgeController({
    required this.client,
    required this.memory,
    NativeModelStore? meaningStore,
    NativeModelStore? scanStore,
    this.exitPatience = const Duration(seconds: 12),
    this.tryAgainAfter = const Duration(minutes: 3),
    DateTime Function()? now,
  }) : _now = now ?? DateTime.now {
    meaningStore?.addListener(tell);
    scanStore?.addListener(tell);
    meaningModel = ModelSwitch(
      this,
      meaningStore,
      wished: () => _kept.meaning?.isInside ?? false,
      keep: ({required bool on}) => _keep(
        _kept.withMeaning(on ? insideModel(meaningModel.entry!) : null),
      ),
      use: _reopen,
    );
    scanModel = ModelSwitch(
      this,
      scanStore,
      wished: () => _kept.scans,
      keep: ({required bool on}) => _keep(_kept.withScans(on: on)),
      use: _readScansNow,
    );
  }

  /// The app's one reader, so a job outlives the page that began it.
  static final KnowledgeController instance = KnowledgeController(
    client: BridgeKnowledgeClient(),
    memory: KnowledgeMemoryStore(appTextStore('own_files')),
    meaningStore: meaningModelStore(),
    scanStore: scanModelStore(),
  );

  final KnowledgeClient client;
  final KnowledgeMemoryStore memory;

  /// The app's own model for the search by meaning, and the one that reads scanned pages.
  late final ModelSwitch meaningModel;
  late final ModelSwitch scanModel;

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

  /// The job that is at work; null before its first word, and as soon as it ended.
  KnowledgeJob? get running =>
      working && _atWork.contains(_job?.state) ? _job : null;
  static const Set<KnowledgeJobState> _atWork = <KnowledgeJobState>{
    KnowledgeJobState.running,
    KnowledgeJobState.paused,
    KnowledgeJobState.folderMissing,
  };

  /// Whether the files of the source [id] are being counted now.
  bool counts(int id) => switch (running) {
    KnowledgeJob(job: KnowledgeJobKind.look, :final int? source) =>
      source == id,
    _ => false,
  };

  /// The folder that is being added, or the last one that was refused. Its field may be closed and opened meanwhile.
  KnowledgeAdding? get adding => _adding;
  KnowledgeAdding? _adding;
  bool get isAdding => _adding != null && _adding!.refusal == null;

  /// Whether a reading of this run came to its end, and none has begun since.
  bool get readDone => _readDone;
  bool _readDone = false;

  /// The source whose count the person asked for, once that ended without a new file.
  int? get unchanged => _unchanged;
  int? _unchanged;
  int? _asksFor;

  /// The person read it, and goes on.
  void forgetUnchanged() {
    if (_unchanged == null) return;
    _unchanged = null;
    tell();
  }

  /// Why the last thing the person wanted, or the reading itself, did not work.
  KnowledgeFailure? get failure => _failure;
  KnowledgeFailure? _failure;

  /// Why the search by meaning cannot go on; the words still work.
  KnowledgeFailure? get meaningFailure => _meaningFailure;
  KnowledgeFailure? _meaningFailure;

  KnowledgeMeaning? get meaning => _meaning;
  KnowledgeMeaning? _meaning;
  bool get meaningOn => meaningStep != ModelStep.off;

  /// Whether the switch can do anything on this computer.
  bool get meaningPossible =>
      meaningModel.entry != null || _offer != null || _kept.meaning != null;

  /// Whether Ollama does the search by meaning. Who has it so keeps it until the switch goes off.
  bool get meaningByOllama => !(_kept.meaning?.isInside ?? true);

  ModelStep get meaningStep =>
      meaningByOllama ? ModelStep.used : meaningModel.step;

  /// How many pages are only pictures and wait for the model that reads them.
  int get scansWaiting => _scansWaiting;
  int _scansWaiting = 0;

  /// Why the scanned pages cannot be read; the other files still can.
  KnowledgeFailure? get scanFailure => _scanFailure;
  KnowledgeFailure? _scanFailure;

  /// The model of Ollama for the search by meaning; only asked for where the app has none of its own.
  KnowledgeMeaningModel? get offer => _offer;
  KnowledgeMeaningModel? _offer;

  @override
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

  /// What [_chosen] was when the index was opened.
  KnowledgeMeaningModel? _openedFor;

  /// Whether the index is open without the chosen model for meaning, because that did not start.
  bool get withoutModel => _withoutModel;
  bool _withoutModel = false;
  Future<void>? _resuming;
  bool _closed = false;

  StreamSubscription<KnowledgeJob>? _watching;
  Completer<void>? _idle;

  /// What is still to do: the looks first, for a person waits for their count.
  final List<_Look> _looks = <_Look>[];
  bool _read = false;
  bool _readScans = false;
  bool _understand = false;

  /// The look that runs, for one that has to be done again.
  _Look? _looking;

  /// The running job was only stopped to let something else through.
  bool _yielding = false;

  /// Nothing starts while the index is opened anew, and the model it had is in use until then.
  bool get opensAnew => _held;
  bool _held = false;
  bool _paused = false;

  /// At the start of the app: goes on where the last run ended, and makes no index when no folder was ever chosen.
  Future<void> resume() => _resuming ??= _resume();

  Future<void> _resume() async {
    await _guard(() async {
      if (!await client.started()) return;
      await _open();
      if (!stopped) _looks.addAll(_sources.where(_isDue).map(_lookAt));
      _read = _readScans = _understand = true;
      await _next();
    });
    _known = true;
    tell();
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
    await _loadModels();
    if (meaningModel.entry == null) _offer = await client.meaningOffer();
    tell();
  }

  Future<void> _open() async {
    if (_opened || _held) return;
    _kept = await memory.load();
    await _loadModels();
    if (meaningModel.entry == null && !meaningByOllama) {
      // Another build of the app ran the model that was chosen; this one runs none.
      _kept = _kept.withMeaning(null);
    }
    await _openIndex();
  }

  Future<void> _loadModels() async {
    await meaningModel.store?.load();
    await scanModel.store?.load();
  }

  /// The model for meaning that the person wants, as far as it is on this computer.
  KnowledgeMeaningModel? get _chosen => switch (_kept.meaning) {
    KnowledgeMeaningModel(isInside: true) =>
      meaningModel.isHere
          ? insideModel(meaningModel.entry!, meaningModel.dir)
          : null,
    final KnowledgeMeaningModel? chosen => chosen,
  };

  Future<void> _openIndex() async {
    final KnowledgeMeaningModel? model = _chosen;
    _withoutModel = false;
    bool open = false;
    try {
      await client.open(meaning: model);
      open = true;
    } on KnowledgeFailure catch (refusal) {
      if (model == null) rethrow;
      // A model that does not start keeps nobody from the files: if it opens without one, that was the reason.
      await client.open();
      open = _withoutModel = true;
      _meaningFailure = refusal;
    } finally {
      _opened = open;
    }
    _openedFor = model;
    await _refresh();
  }

  Future<void> _refresh() async {
    _sources = await client.sources();
    _meaning = await client.meaning();
    _scansWaiting = await client.scansWaiting();
    _freeBytes = await client.freeBytes();
    tell();
  }

  @override
  Future<void> measure() async => _freeBytes = await client.freeBytes();

  @override
  bool get isClosed => _closed;

  @override
  Future<void> guarded(Future<void> Function() action) =>
      _guard(action, keeps: true);

  @override
  void tell() {
    if (!_closed) notifyListeners();
  }

  /// Runs what the person asked for and returns its refusal. Unless the caller shows it ([quiet]) it becomes [failure];
  /// [keeps] leaves an older one there.
  Future<KnowledgeFailure?> _guard(
    Future<void> Function() action, {
    bool quiet = false,
    bool keeps = false,
  }) async {
    if (!keeps) _failure = _unchanged = _asksFor = null;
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
    tell();
    return refusal;
  }

  /// Adds the folder [root] and counts what is in it. A refusal stays in [adding], for the field to show.
  Future<KnowledgeFailure?> add(String root) async {
    _adding = (root: root, refusal: null);
    tell();
    final KnowledgeFailure? refusal = await _guard(quiet: true, () async {
      await _open();
      final int id = await _addSource(root);
      await _refresh();
      await _look((id: id, acceptMissing: false));
    });
    _adding = refusal == null ? null : (root: root, refusal: refusal);
    tell();
    return refusal;
  }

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
      _guard(() {
        _asksFor = acceptMissing ? null : id;
        return _look((id: id, acceptMissing: acceptMissing));
      });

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
    // The refusal says to remove this one first.
    if (_adding?.refusal?.source == id) _adding = null;
    await client.removeSource(id);
    // The core erases it in a job of its own or after the running one; the preparing takes hours, so it begins anew.
    if (running?.job == KnowledgeJobKind.understand) _yield();
    _watch();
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
      _looking = null;
      client.stop();
    } else {
      client.stop();
      _dropTry();
      await _keep(_kept.withStopped(true));
    }
  }

  /// Goes on after a stop or a failure, that of the opening included.
  Future<KnowledgeFailure?> goOn() => _guard(() async {
    await (_opened ? _reopen() : _open());
    if (_leftAlone > 0) _lookAtLeft();
    await _goOn();
  });

  Future<void> _goOn() async {
    _paused = false;
    _dropTry();
    if (!_withoutModel) _meaningFailure = null;
    _scanFailure = null;
    _read = _readScans = _understand = true;
    await _keep(_kept.withStopped(false));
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
    tell();
    return this.memory.save(memory);
  }

  /// The switch of the search by meaning. On takes the app's own model wherever this build runs it, and Ollama's only where
  /// it does not. Off ends a download and the preparing at once, and keeps what is done.
  Future<KnowledgeFailure?> setMeaning({required bool on}) => _guard(() async {
    if (meaningModel.entry != null) {
      if (await meaningModel.turn(on: on)) await _reopen();
    } else if (!on || _offer != null) {
      await _keep(_kept.withMeaning(on ? _offer : null));
      await _reopen();
    }
  });

  /// The switch of the scanned pages. Off keeps the pages that are read.
  Future<KnowledgeFailure?> setScans({required bool on}) => _guard(() async {
    if (!await scanModel.turn(on: on)) return;
    if (on) return _readScansNow();
    _scanFailure = null;
    if (running?.job == KnowledgeJobKind.scans) _yield();
  });

  Future<void> _readScansNow() {
    _scanFailure = null;
    _readScans = true;
    return _next();
  }

  /// What the search for an answer met. A model that is damaged shows only there once all files are prepared, and one
  /// that had too little memory works again with a later question.
  void searched(KnowledgeFailure? wordsOnly) {
    if (meaningByOllama || meaningStep != ModelStep.used) return;
    final bool isLost = wordsOnly?.text == TextFailureKind.modelLoadFailed;
    final bool isBack =
        wordsOnly == null && _meaning?.state == KnowledgeMeaningState.ready;
    if (!isLost && !isBack) return;
    _meaningFailure = wordsOnly;
    tell();
  }

  /// For a model that is here and does not run: the same download once more. Done as soon as that runs.
  Future<void> renewMeaning() async {
    await setMeaning(on: false);
    if (await meaningModel.erase()) unawaited(meaningModel.fetch());
  }

  Future<void> renewScans() async {
    await setScans(on: false);
    if (await scanModel.erase()) unawaited(scanModel.fetch());
  }

  /// Opens the index anew with what is chosen now, once the running job made room; without a change nothing has to.
  Future<void> _reopen() async {
    if (_held || (_openedFor == _chosen && !_withoutModel)) return;
    _held = true;
    try {
      // Whoever changes the choice meanwhile leaves it to this one.
      do {
        await _rests();
        _meaningFailure = null;
        await _openIndex();
      } while (_openedFor != _chosen);
      _understand = true;
    } finally {
      _held = false;
    }
    await _next();
  }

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
    final List<Future<void>> cut = <Future<void>>[
      ?meaningModel.cut(),
      ?scanModel.cut(),
    ];
    if (_opened) {
      client
        ..askStop()
        ..stop();
    }
    try {
      await Future.wait<void>(<Future<void>>[
        // Erasing what was taken out is a job too, and nobody here started that one.
        if (_opened) _idle?.future ?? client.watch().drain<void>(),
        ...cut,
      ]).timeout(exitPatience);
    } on Object {
      // A file that hangs, or a job that failed: the app ends all the same.
    }
  }

  /// Nobody waits for the erasing, which takes minutes, or for the scanned pages and the preparing, which take hours. The
  /// core goes on with the first one by itself, and the others come again after the rest.
  void _makeRoom() {
    switch (running?.job) {
      case KnowledgeJobKind.tidy when _pick() != null:
        client.stop();
      case KnowledgeJobKind.understand || KnowledgeJobKind.scans
          when _looks.isNotEmpty || _readNext:
      case KnowledgeJobKind.understand when _scansNext:
        _yield();
      case _:
    }
  }

  void _yield() {
    if (_yielding) return;
    _yielding = true;
    client.stop();
  }

  Future<void> _next() async {
    if (_closed || _held) return;
    if (working) {
      _makeRoom();
      return;
    }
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
    if (_scansNext) return () => client.readScans(scanModel.dir!);
    if (_understand && _waitsForMeaning) {
      return () => client.understand(
        again: _meaning!.state == KnowledgeMeaningState.otherModel,
      );
    }
    return null;
  }

  bool get _readNext => _read && _sources.toRead > 0;

  bool get _scansNext =>
      _readScans && _scansWaiting > 0 && scanModel.step == ModelStep.used;

  bool get _waitsForMeaning => switch (_meaning?.state) {
    KnowledgeMeaningState.making || KnowledgeMeaningState.otherModel => true,
    _ => false,
  };

  /// Takes the job that [_pick] chose off the list. What is wished for meanwhile counts as new.
  void _began() {
    if (_looks.isNotEmpty) {
      _looking = _looks.removeAt(0);
    } else if (_readNext) {
      _read = _readDone = false;
      _leftAlone = 0;
    } else if (_scansNext) {
      _readScans = false;
    } else {
      _understand = false;
    }
  }

  void _watch() {
    if (working) return;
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
        _makeRoom();
        tell();
      },
      onError: (Object _) {},
      onDone: () => unawaited(_ended()),
    );
    // A paused reading that made room for a count goes on paused.
    if (_paused) client.pause(paused: true);
    tell();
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
      _answerLook();
      await _next();
    });
  }

  /// Without a word the person who asked for new files would wait for one.
  void _answerLook() {
    final KnowledgeJob? job = _job;
    if (job?.job != KnowledgeJobKind.look || job?.source != _asksFor) return;
    // It is counted once more, and that count answers.
    if (_looks.any((_Look look) => look.id == _asksFor)) return;
    final KnowledgeSource? source = _sources
        .where((KnowledgeSource source) => source.id == _asksFor)
        .firstOrNull;
    _asksFor = null;
    if (job?.state == KnowledgeJobState.done &&
        source != null &&
        source.approved &&
        source.doubt == null &&
        <KnowledgeSource>[source].toRead == 0) {
      _unchanged = source.id;
    }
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
        _readDone = job.state == KnowledgeJobState.done;
        _leftAlone = _readDone ? job.leftWaiting : 0;
        // The passages of what was read wait for their meaning now.
        _readScans = _understand = true;
        _failure = refusal ?? _failure;
      case KnowledgeJobKind.scans:
        _readScans |= _yielding;
        _understand = true;
        _scanFailure = refusal;
      case KnowledgeJobKind.understand:
        _understand |= _yielding;
        _meaningFailure = refusal;
      case KnowledgeJobKind.tidy:
        _failure = refusal ?? _failure;
    }
  }

  void _settleLook(KnowledgeJob job, KnowledgeFailure? refusal) {
    final int? id = job.source;
    // It only made room for the index to be opened anew, and somebody still waits for the figures.
    if (_yielding && job.state == KnowledgeJobState.stopped) {
      if (_looking case final _Look look) _looks.insert(0, look);
      return;
    }
    if (job.state == KnowledgeJobState.done) {
      _unseen.remove(id);
      if (id != null) _shut[id] = job.unreadableFolders;
      _read = _readScans = _understand = true;
      return;
    }
    switch (refusal?.kind) {
      case KnowledgeFailureKind.sourceChanged:
        // It was renamed meanwhile, or taken out, and then nobody looks for it any more.
        if (_looking case final _Look look) _looks.insert(0, look);
      case KnowledgeFailureKind.folderMissing when id != null:
        // Unplugged or asleep, which is no fault: a notice of its own says it.
        _unseen.add(id);
      case _:
        _failure = refusal ?? _failure;
    }
  }
}
