import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter_rust_bridge/flutter_rust_bridge.dart'
    show AnyhowException;
import 'package:omni_accelerant/Pages/AiPlaygroundPage/language_models.dart';
import 'package:omni_accelerant/src/rust/api/text_models.dart';
import 'package:omni_accelerant/src/storage/folder_stub.dart'
    if (dart.library.io) 'package:omni_accelerant/src/storage/folder_io.dart';
import 'package:path_provider/path_provider.dart';

/// Downloaded language models live under the app's support directory, never beside the app or in a checkout.
Future<String> defaultModelRoot() async =>
    '${(await getApplicationSupportDirectory()).path}/models/llm';

/// The models of one of OxidANT's locks on this device, those of `llm.lock` unless [offers] names others: which are
/// unpacked, their sizes, and the one download running.
class NativeModelStore extends ChangeNotifier {
  NativeModelStore({
    Future<String> Function()? root,
    this.archiveBytes = modelArchiveBytes,
    this.offers = textModelCatalog,
  }) : _root = root ?? defaultModelRoot;

  /// Every store with a download, the running one first. The core loads one model at a time, and its cancel ends
  /// whichever that is.
  static final List<NativeModelStore> _line = <NativeModelStore>[];

  final Future<String> Function() _root;

  /// What this build can download, as the core says it.
  final List<TextModelEntry> Function() offers;

  /// The known downloads in bytes, by SHA-256.
  final Map<String, int> archiveBytes;
  String? root;
  List<TextModelEntry> catalog = const <TextModelEntry>[];

  /// Unpacked, checked directories by archive file.
  final Map<String, String> installed = <String, String>{};

  /// The archive file being downloaded, or waiting for that.
  String? downloading;

  /// Whether another store's download has to end first.
  bool get waits => downloading != null && _line.first != this;

  /// Whether the running download was cancelled and the core has not ended it yet. Over a dead connection that takes up
  /// to a minute.
  bool get ends => _ends;
  bool _ends = false;
  int bytes = 0;
  int? total;

  /// Whether all bytes are here: the core goes silent until the model is unpacked, and no cancel stops it then.
  bool get unpacks =>
      downloading != null && (total ?? 0) > 0 && bytes >= total!;

  /// The last download's typed failure; cleared by the next download.
  TextModelFailure? failure;

  /// A failure without a kind, such as a panic in the core.
  String? error;
  StreamSubscription<TextModelEvent>? _run;
  Completer<String?>? _result;
  VoidCallback? _begin;
  Future<void>? _loading;
  bool _disposed = false;

  /// Reads the catalog and what is unpacked once, all of it on this device.
  Future<void> load() => _loading ??= _load();

  Future<void> _load() async {
    try {
      final at = root = await _root();
      catalog = offers();
      for (final model in catalog) {
        clearLeftovers(at, leftoverOf(model));
        final dir = textModelInstalled(entry: model, root: at);
        if (dir != null) installed[model.file] = dir;
      }
      error = null;
    } on Object catch (e) {
      // Said on the page, which would otherwise offer nothing and not say why; the next visit tries again.
      error = _words(e);
      _loading = null;
    }
    _notify();
  }

  /// What the core leaves of [model] when the app ends in the middle: a part of the archive, or a half unpacked folder
  /// that carries the number of its program.
  @visibleForTesting
  static RegExp leftoverOf(TextModelEntry model) => RegExp(
    '^\\.(${RegExp.escape(model.file)}\\.part'
    '|${RegExp.escape(model.name)}\\.\\d+\\.\\d+\\.\\d+)\$',
  );

  /// How much [model]'s download is; null for one the app does not know, whose server says it once the download runs.
  int? bytesOf(TextModelEntry model) => archiveBytes[model.sha256];

  /// Fetches, checks and unpacks [model]; completes with its directory, or null after a failure this store keeps.
  Future<String?> download(TextModelEntry model) {
    final at = root;
    if (downloading != null || at == null) return Future<String?>.value();
    downloading = model.file;
    bytes = 0;
    total = bytesOf(model);
    failure = null;
    error = null;
    final result = _result = Completer<String?>();
    _begin = () => _fetch(model, at);
    _line.add(this);
    waits ? _notify() : _begin!();
    return result.future;
  }

  void _fetch(TextModelEntry model, String at) {
    _run = textModelDownload(entry: model, root: at).listen(
      (event) {
        switch (event.kind) {
          case TextModelEventKind.progress:
            // The core forgets a cancel that came before it began, so it hears it again.
            if (_ends) textModelCancel();
            bytes = event.bytes.toInt();
            total = event.total?.toInt() ?? total;
            _notify();
          case TextModelEventKind.done:
            installed[model.file] = event.modelDir!;
            _finish(event.modelDir);
          case TextModelEventKind.failed:
            failure = _ends ? _cancelled : event.failure;
            _finish();
        }
      },
      onError: (Object e) {
        _ends ? failure = _cancelled : error = _words(e);
        _finish();
      },
      onDone: _finish,
    );
    // One that waited says that it runs.
    _notify();
  }

  /// Ends this store's download, and lets the next one in the line begin.
  void _finish([String? dir]) {
    if (downloading == null) return;
    final bool ran = !waits;
    downloading = null;
    _ends = false;
    unawaited(_run?.cancel());
    _run = null;
    _line.remove(this);
    if (ran) _line.firstOrNull?._begin!();
    _result!.complete(dir);
    _notify();
  }

  /// The person goes on without the model, so nobody needs the last failure any more.
  void forget() => failure = error = null;

  /// A download that the person ended has no other failure, whatever the core met meanwhile.
  static const TextModelFailure _cancelled = TextModelFailure(
    kind: TextModelFailureKind.cancelled,
    message: '',
  );

  /// Ends the download before its next chunk; the core deletes what it had.
  void cancel() {
    if (downloading == null || _ends) return;
    if (waits) {
      failure = _cancelled;
      return _finish();
    }
    _ends = true;
    textModelCancel();
    _notify();
  }

  /// Deletes what was unpacked of [model]; false while a program still holds it.
  bool remove(TextModelEntry model) {
    final String? dir = installed[model.file];
    if (dir == null) return true;
    if (!eraseFolder(dir)) return false;
    installed.remove(model.file);
    _notify();
    return true;
  }

  /// The room that the unpacked [model] takes; 0 when it is not there.
  int roomOf(TextModelEntry model) => switch (installed[model.file]) {
    final String dir => folderBytes(dir),
    null => 0,
  };

  static String _words(Object failure) =>
      failure is AnyhowException ? failure.message : '$failure';

  void _notify() {
    if (!_disposed) notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    cancel();
    _finish();
    super.dispose();
  }
}
