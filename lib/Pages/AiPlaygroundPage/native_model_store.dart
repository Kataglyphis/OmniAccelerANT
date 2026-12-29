import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter_rust_bridge/flutter_rust_bridge.dart'
    show AnyhowException;
import 'package:omni_accelerant/src/rust/api/text_models.dart';
import 'package:path_provider/path_provider.dart';

/// Downloaded language models live under the app's support directory, never beside the app or in a checkout.
Future<String> defaultModelRoot() async =>
    '${(await getApplicationSupportDirectory()).path}/models/llm';

/// The models of OxidANT's `llm.lock` on this device: which are unpacked, their sizes, and the one download running.
class NativeModelStore extends ChangeNotifier {
  NativeModelStore({Future<String> Function()? root})
    : _root = root ?? defaultModelRoot;

  final Future<String> Function() _root;
  String? root;
  List<TextModelEntry> catalog = const <TextModelEntry>[];

  /// Bytes by archive file, as the server announces them.
  final Map<String, int> sizes = <String, int>{};

  /// Unpacked, checked directories by archive file.
  final Map<String, String> installed = <String, String>{};

  /// The archive file being downloaded.
  String? downloading;
  int bytes = 0;
  int? total;

  /// The last download's typed failure; cleared by the next download.
  TextModelFailure? failure;

  /// A failure without a kind, such as a panic in the core.
  String? error;
  StreamSubscription<TextModelEvent>? _run;
  Future<void>? _loading;
  bool _disposed = false;

  /// Reads the catalog and what is unpacked once; the sizes follow as the servers answer.
  Future<void> load() => _loading ??= _load();

  Future<void> _load() async {
    try {
      final at = root = await _root();
      catalog = textModelCatalog();
      for (final model in catalog) {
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
    for (final model in catalog) {
      try {
        final size = await textModelSize(entry: model);
        if (size != null) sizes[model.file] = size.toInt();
      } on Object {
        // Offline the size stays unknown; the download names the failure.
        continue;
      }
      _notify();
    }
  }

  /// Fetches, checks and unpacks [model]; completes with its directory, or null after a failure this store keeps.
  Future<String?> download(TextModelEntry model) {
    final at = root;
    if (downloading != null || at == null) return Future<String?>.value();
    downloading = model.file;
    bytes = 0;
    total = sizes[model.file];
    failure = null;
    error = null;
    _notify();
    final result = Completer<String?>();
    void finish(String? dir) {
      downloading = null;
      _run = null;
      if (!result.isCompleted) result.complete(dir);
      _notify();
    }

    _run = textModelDownload(entry: model, root: at).listen(
      (event) {
        switch (event.kind) {
          case TextModelEventKind.progress:
            bytes = event.bytes.toInt();
            total = event.total?.toInt() ?? total;
            _notify();
          case TextModelEventKind.done:
            installed[model.file] = event.modelDir!;
            finish(event.modelDir);
          case TextModelEventKind.failed:
            failure = event.failure;
            finish(null);
        }
      },
      onError: (Object e) {
        error = _words(e);
        finish(null);
      },
      onDone: () => finish(null),
    );
    return result.future;
  }

  /// Ends the running download before its next chunk; the core deletes what it had.
  void cancel() {
    if (downloading != null) textModelCancel();
  }

  static String _words(Object failure) =>
      failure is AnyhowException ? failure.message : '$failure';

  void _notify() {
    if (!_disposed) notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    cancel();
    _run?.cancel();
    super.dispose();
  }
}
