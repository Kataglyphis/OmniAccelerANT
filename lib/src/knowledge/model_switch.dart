import 'package:omni_accelerant/Pages/AiPlaygroundPage/native_model_store.dart';
import 'package:omni_accelerant/src/rust/api/text_models.dart';

/// How far a switch is that needs one of the app's own models.
enum ModelStep {
  off,

  /// The person wants it, and the model is not on this computer.
  offered,
  fetching,

  /// The model is here, and the reader works with it.
  used,
}

/// What a [ModelSwitch] needs of the reader it belongs to.
abstract interface class ModelSwitchOwner {
  /// The room left on the disk of the index, as far as anybody knows; [measure] looks again.
  int? get freeBytes;
  Future<void> measure();

  /// The app is about to end.
  bool get isClosed;

  /// Runs [action], and keeps its refusal for the page.
  Future<void> guarded(Future<void> Function() action);

  void tell();
}

/// One of the app's own models behind a switch of the files page: offered, fetched, used and deleted. It belongs to the
/// reader and not to the page, so a download outlives the page.
class ModelSwitch {
  ModelSwitch(
    this._owner,
    this.store, {
    required this.wished,
    required this.keep,
    required this.use,
  });

  final ModelSwitchOwner _owner;

  /// Null where this build runs no such model.
  final NativeModelStore? store;

  /// Whether the last kept choice asks for this model.
  final bool Function() wished;

  /// Keeps the choice over the end of the app.
  final Future<void> Function({required bool on}) keep;

  /// What follows once the model is here.
  final Future<void> Function() use;

  /// The switch is on, and the person has not decided about the download yet.
  bool _asks = false;

  /// The person ended the download, and has not touched the switch since.
  bool _unwanted = false;

  TextModelEntry? get entry => store?.catalog.firstOrNull;

  /// Its folder; null while it is not on this computer, or not whole.
  String? get dir => store?.installed[entry?.file];
  bool get isHere => dir != null;

  bool get isOn => step != ModelStep.off;

  ModelStep get step => switch (wished()) {
    // Off at once, also while the core still ends the download.
    false when !_asks => ModelStep.off,
    _ when store?.downloading != null => ModelStep.fetching,
    false => ModelStep.offered,
    true => isHere ? ModelStep.used : ModelStep.offered,
  };

  /// Whether the model was wanted before and is not here: the app ended during the download, or a file of it is gone.
  bool get isMissing => step == ModelStep.offered && wished();

  /// Whether the last wish to delete the model failed, because something still holds it.
  bool get stays => _stays;
  bool _stays = false;

  /// The room that the download takes until it is unpacked: the archive, and its content of 1.23 times that.
  int get roomNeeded => ((store!.bytesOf(entry!) ?? 0) * 2.3).round();

  int? get freeBytes => _owner.freeBytes;

  /// Whether the disk has less than that, as far as anybody knows.
  bool get isTooFull => (_owner.freeBytes ?? roomNeeded) < roomNeeded;

  /// On takes the model that is here; one that is not is only offered. Off ends a download at once. True when the choice
  /// has changed, and the reader has to follow it.
  Future<bool> turn({required bool on}) async {
    _stays = _unwanted = false;
    if (on && !isHere) {
      _asks = true;
      _owner.tell();
      // The person may have made room since the last look.
      await _owner.measure();
      return false;
    }
    _asks = false;
    final Future<void> kept = keep(on: on);
    if (!on) {
      store
        ?..forget()
        ..cancel();
    }
    await kept;
    return true;
  }

  /// Downloads the model and uses it once it is here, whichever page is open then. The wish is kept, so an end of the app
  /// in between is told at the next start.
  Future<void> fetch() async {
    final TextModelEntry? own = entry;
    if (own == null || store!.downloading != null) return;
    _asks = true;
    if (isTooFull && !await _hasRoomNow()) return;
    _unwanted = false;
    final Future<String?> coming = store!.download(own);
    _coming = coming;
    await keep(on: true);
    final String? dir = await coming;
    // Whoever turned the switch off meanwhile, or closed the app, wants nothing more of it.
    if (_owner.isClosed || !isOn) return;
    await _owner.guarded(() => _came(dir));
  }

  Future<String?>? _coming;

  /// A download into a full disk would take minutes, fill it up and fail. False also for whoever changed the mind or
  /// pressed twice.
  Future<bool> _hasRoomNow() async {
    await _owner.guarded(_owner.measure);
    return !isTooFull && isOn && store!.downloading == null;
  }

  /// What the end of a download leads to; [dir] is null without a model.
  Future<void> _came(String? dir) async {
    if (dir != null) {
      _asks = false;
      // The switch may have gone off and on while the core ended the download. It is on, so the model is used.
      if (_unwanted == wished()) await keep(on: !_unwanted);
      return use();
    }
    if (store!.failure?.kind == TextModelFailureKind.cancelled) {
      _asks = true;
      await keep(on: false);
    }
    await _owner.measure();
  }

  /// Ends the download. A model that is only being unpacked comes all the same; it stays then, and nothing uses it.
  void cancel() {
    _unwanted = true;
    store!.cancel();
  }

  /// Deletes the downloaded model; the switch is off by then. True once it is gone.
  Future<bool> erase() async {
    final TextModelEntry own = entry!;
    _stays = false;
    // The core closes a model a moment after it is left, and Windows deletes no file that is still open.
    for (int tries = 0; ; tries++) {
      // Whoever turned the switch on meanwhile wants it.
      if (isOn) return false;
      if (store!.remove(own)) break;
      if (tries == 10) {
        _stays = true;
        _owner.tell();
        return false;
      }
      await Future<void>.delayed(const Duration(milliseconds: 300));
    }
    await _owner.guarded(_owner.measure);
    return true;
  }

  /// At the end of the app. A download that is cut deletes what it had, which takes a moment; one over a dead connection
  /// holds no window open. One that is all here is unpacked first, or the next start would fetch it again.
  Future<void>? cut() {
    if (store?.unpacks ?? false) return _coming;
    store?.cancel();
    return _coming?.timeout(const Duration(seconds: 1), onTimeout: () => null);
  }
}
