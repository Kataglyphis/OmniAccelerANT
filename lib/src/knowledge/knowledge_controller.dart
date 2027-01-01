import 'dart:async';

import 'package:flutter/foundation.dart';

import 'package:omni_accelerant/Pages/AiPlaygroundPage/native_model_store.dart';
import 'package:omni_accelerant/src/knowledge/knowledge_client.dart';
import 'package:omni_accelerant/src/knowledge/knowledge_figures.dart';
import 'package:omni_accelerant/src/knowledge/knowledge_memory.dart';
import 'package:omni_accelerant/src/knowledge/meaning_model.dart';
import 'package:omni_accelerant/src/rust/api/knowledge.dart';
import 'package:omni_accelerant/src/rust/api/text.dart' show TextFailureKind;
import 'package:omni_accelerant/src/rust/api/text_models.dart';
import 'package:omni_accelerant/src/storage/text_store.dart';

/// A source to count; [acceptMissing] believes that what is not found any more is really gone.
typedef _Look = ({int id, bool acceptMissing});

/// A folder that the person wants added; without a [refusal] the index still works on it.
typedef KnowledgeAdding = ({String root, KnowledgeFailure? refusal});

const KnowledgeFailure _internal = KnowledgeFailure(
  kind: KnowledgeFailureKind.internal,
);

/// Reads the user's folders in the background, one job after the other, whichever page is open.
class KnowledgeController extends ChangeNotifier {
  KnowledgeController({
    required this.client,
    required this.memory,
    this.models,
    this.exitPatience = const Duration(seconds: 12),
    this.tryAgainAfter = const Duration(minutes: 3),
    DateTime Function()? now,
  }) : _now = now ?? DateTime.now {
    models?.addListener(_tell);
  }

  /// The app's one reader, so a job outlives the page that began it.
  static final KnowledgeController instance = KnowledgeController(
    client: BridgeKnowledgeClient(),
    memory: KnowledgeMemoryStore(appTextStore('own_files')),
    models: meaningModelStore(),
  );

  final KnowledgeClient client;
  final KnowledgeMemoryStore memory;

  /// The app's own model for the search by meaning. It stands here and not on the page, so a download outlives the page.
  final NativeModelStore? models;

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
    _tell();
  }

  /// Why the last thing the person wanted, or the reading itself, did not work.
  KnowledgeFailure? get failure => _failure;
  KnowledgeFailure? _failure;

  /// Why the search by meaning cannot go on; the words still work.
  KnowledgeFailure? get meaningFailure => _meaningFailure;
  KnowledgeFailure? _meaningFailure;

  KnowledgeMeaning? get meaning => _meaning;
  KnowledgeMeaning? _meaning;
  bool get meaningOn => meaningStep != MeaningStep.off;

  /// The app's own model for the search by meaning; null where this build runs none.
  TextModelEntry? get ownModel => models?.catalog.firstOrNull;

  /// Its folder; null while it is not on this computer, or not whole.
  String? get _ownDir => models?.installed[ownModel?.file];
  bool get ownModelHere => _ownDir != null;

  /// Whether the switch can do anything on this computer.
  bool get meaningPossible =>
      ownModel != null || _offer != null || _kept.meaning != null;

  /// Whether Ollama does the search by meaning. Who has it so keeps it until the switch goes off.
  bool get meaningByOllama => !(_kept.meaning?.isInside ?? true);

  MeaningStep get meaningStep => switch (_kept.meaning) {
    _ when meaningByOllama => MeaningStep.used,
    // Off at once, also while the core still ends the download.
    null when !_asksForModel => MeaningStep.off,
    _ when models?.downloading != null => MeaningStep.fetching,
    null => MeaningStep.offered,
    _ => ownModelHere ? MeaningStep.used : MeaningStep.offered,
  };

  /// The switch is on, and the person has not decided about the download yet.
  bool _asksForModel = false;

  /// The person ended the download, and has not touched the switch since.
  bool _unwanted = false;

  /// The room that the download takes until the model is unpacked.
  int get roomNeeded => roomToUnpack(models!.bytesOf(ownModel!) ?? 0);

  /// Whether the disk has less than that, as far as anybody knows.
  bool get isTooFull => (_freeBytes ?? roomNeeded) < roomNeeded;

  /// Whether the model was wanted before and is not here: the app ended during the download, or a file of it is gone.
  bool get modelMissing =>
      meaningStep == MeaningStep.offered && _kept.meaning != null;

  /// Whether the last wish to delete the model failed, because something still holds it.
  bool get modelStays => _modelStays;
  bool _modelStays = false;

  /// The model of Ollama for the search by meaning; only asked for where the app has none of its own.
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
    await models?.load();
    if (ownModel == null) _offer = await client.meaningOffer();
    _tell();
  }

  Future<void> _open() async {
    if (_opened || _held) return;
    _kept = await memory.load();
    await models?.load();
    if (ownModel == null && !meaningByOllama) {
      // Another build of the app ran the model that was chosen; this one runs none.
      _kept = KnowledgeMemory(stopped: stopped);
    }
    await _openIndex();
  }

  /// The model for meaning that the person wants, as far as it is on this computer.
  KnowledgeMeaningModel? get _chosen => switch (_kept.meaning) {
    KnowledgeMeaningModel(isInside: true) =>
      ownModelHere ? insideModel(ownModel!, _ownDir) : null,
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
    _tell();
    return refusal;
  }

  /// Adds the folder [root] and counts what is in it. A refusal stays in [adding], for the field to show.
  Future<KnowledgeFailure?> add(String root) async {
    _adding = (root: root, refusal: null);
    _tell();
    final KnowledgeFailure? refusal = await _guard(quiet: true, () async {
      await _open();
      final int id = await _addSource(root);
      await _refresh();
      await _look((id: id, acceptMissing: false));
    });
    _adding = refusal == null ? null : (root: root, refusal: refusal);
    _tell();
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
      await _keep(KnowledgeMemory(stopped: true, meaning: _kept.meaning));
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

  /// The one switch. On takes the app's own model wherever this build runs it, and Ollama's only where it does not; one
  /// that is not here yet is only offered. Off ends a download and the preparing at once, and keeps what is done.
  Future<KnowledgeFailure?> setMeaning({required bool on}) => _guard(() async {
    _modelStays = _unwanted = false;
    final TextModelEntry? own = ownModel;
    if (on && own != null && !ownModelHere) {
      _asksForModel = true;
      _tell();
      // The person may have made room since the last look.
      _freeBytes = await client.freeBytes();
      return;
    }
    if (on && own == null && _offer == null) return;
    _asksForModel = false;
    final Future<void> kept = _keep(
      KnowledgeMemory(
        stopped: stopped,
        meaning: !on
            ? null
            : own == null
            ? _offer
            : insideModel(own),
      ),
    );
    if (!on) {
      models
        ?..forget()
        ..cancel();
    }
    await kept;
    await _reopen();
  });

  /// Downloads the app's own model and uses it once it is here, whichever page is open then. The wish is kept, so an end
  /// of the app in between is told at the next start.
  Future<void> fetchMeaning() async {
    final TextModelEntry? own = ownModel;
    if (own == null || models!.downloading != null) return;
    _asksForModel = true;
    if (isTooFull && !await _hasRoomNow()) return;
    _unwanted = false;
    final Future<String?> coming = models!.download(own);
    _coming = coming;
    await _keep(KnowledgeMemory(stopped: stopped, meaning: insideModel(own)));
    final String? dir = await coming;
    // Whoever turned the switch off meanwhile, or closed the app, wants nothing more of it.
    if (_closed || !meaningOn) return;
    await _guard(keeps: true, () => _came(own, dir));
  }

  Future<String?>? _coming;

  /// A download into a full disk would take minutes, fill it up and fail. False also for whoever changed the mind or
  /// pressed twice.
  Future<bool> _hasRoomNow() async {
    await _guard(
      keeps: true,
      () async => _freeBytes = await client.freeBytes(),
    );
    return !isTooFull && meaningOn && models!.downloading == null;
  }

  /// What the end of a download leads to; [dir] is null without a model.
  Future<void> _came(TextModelEntry own, String? dir) async {
    if (dir != null) {
      _asksForModel = false;
      // The switch may have gone off and on while the core ended the download. It is on, so the model is used.
      final KnowledgeMeaningModel? wish = _unwanted ? null : insideModel(own);
      if (wish != _kept.meaning) {
        await _keep(KnowledgeMemory(stopped: stopped, meaning: wish));
      }
      return _reopen();
    }
    if (models!.failure?.kind == TextModelFailureKind.cancelled) {
      _asksForModel = true;
      await _keep(KnowledgeMemory(stopped: stopped));
    }
    _freeBytes = await client.freeBytes();
  }

  /// Ends the download. A model that is only being unpacked comes all the same; it stays then, and nothing uses it.
  void cancelFetch() {
    _unwanted = true;
    models!.cancel();
  }

  /// What the search for an answer met. A model that is damaged shows only there once all files are prepared, and one
  /// that had too little memory works again with a later question.
  void searched(KnowledgeFailure? wordsOnly) {
    if (meaningByOllama || meaningStep != MeaningStep.used) return;
    final bool isLost = wordsOnly?.text == TextFailureKind.modelLoadFailed;
    final bool isBack =
        wordsOnly == null && _meaning?.state == KnowledgeMeaningState.ready;
    if (!isLost && !isBack) return;
    _meaningFailure = wordsOnly;
    _tell();
  }

  /// Deletes the downloaded model; the search by meaning is off by then. True once it is gone.
  Future<bool> eraseModel() async {
    final TextModelEntry own = ownModel!;
    _modelStays = false;
    // The core closes an index a moment after it is left, and Windows deletes no file that is still open.
    for (int tries = 0; ; tries++) {
      // Whoever turned the switch on meanwhile wants it.
      if (meaningOn) return false;
      if (models!.remove(own)) break;
      if (tries == 10) {
        _modelStays = true;
        _tell();
        return false;
      }
      await Future<void>.delayed(const Duration(milliseconds: 300));
    }
    await _guard(_refresh, keeps: true);
    return true;
  }

  /// For a model that is here and does not run: the same download once more. Done as soon as that runs.
  Future<void> renewMeaning() async {
    await setMeaning(on: false);
    if (await eraseModel()) unawaited(fetchMeaning());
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
    final Future<void>? cut = _cut();
    if (_opened) {
      client
        ..askStop()
        ..stop();
    }
    try {
      await Future.wait<void>(<Future<void>>[
        // Erasing what was taken out is a job too, and nobody here started that one.
        if (_opened) _idle?.future ?? client.watch().drain<void>(),
        ?cut,
      ]).timeout(exitPatience);
    } on Object {
      // A file that hangs, or a job that failed: the app ends all the same.
    }
  }

  /// A download that is cut deletes what it had, which takes a moment; one over a dead connection holds no window open.
  /// One that is all here is unpacked first, or the next start would fetch it again.
  Future<void>? _cut() {
    if (models?.unpacks ?? false) return _coming;
    models?.cancel();
    return _coming?.timeout(const Duration(seconds: 1), onTimeout: () => null);
  }

  /// Nobody waits for the erasing, which takes minutes, or for the preparing, which takes hours. The core goes on with
  /// the first one by itself, and the second one comes again after the rest.
  void _makeRoom() {
    switch (running?.job) {
      case KnowledgeJobKind.tidy when _pick() != null:
        client.stop();
      case KnowledgeJobKind.understand when _looks.isNotEmpty || _readNext:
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
      _read = _readDone = false;
      _leftAlone = 0;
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
    // It only made room for the index to be opened anew, and somebody still waits for the figures.
    if (_yielding && job.state == KnowledgeJobState.stopped) {
      if (_looking case final _Look look) _looks.insert(0, look);
      return;
    }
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
        // Unplugged or asleep, which is no fault: a notice of its own says it.
        _unseen.add(id);
      case _:
        _failure = refusal ?? _failure;
    }
  }
}
