import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:omni_accelerant/Pages/AiPlaygroundPage/native_model_store.dart';
import 'package:omni_accelerant/src/rust/api/knowledge.dart';
import 'package:omni_accelerant/src/rust/api/text_models.dart';
import 'package:omni_accelerant/src/rust/frb_generated.dart';

/// The app's own model for the search by meaning, as the core names it.
const TextModelEntry meaningEntry = TextModelEntry(
  name: 'meaning-cpu',
  file: 'meaning-cpu.tar.xz',
  sha256: 'aa',
  url: 'https://example.invalid/meaning-cpu.tar.xz',
);
const int meaningBytes = 283000000;

/// The app's own model that reads scanned pages.
const TextModelEntry scanEntry = TextModelEntry(
  name: 'scans-onnx',
  file: 'scans-onnx.tar.xz',
  sha256: 'cc',
  url: 'https://example.invalid/scans-onnx.tar.xz',
);
const int scanBytes = 73000000;

/// A model that talks.
const TextModelEntry talkingEntry = TextModelEntry(
  name: 'smollm2_135m_instruct-cpu',
  file: 'smol.tar.xz',
  sha256: 'bb',
  url: 'https://example.invalid/smol.tar.xz',
);

/// The core's downloads, led by a test: one at a time, and a cancel ends whichever runs.
class FakeModels extends Fake implements RustLibApi {
  /// Where the test says that a model is unpacked, by its archive.
  Map<String, String> installed = <String, String>{};
  List<TextModelEntry> meaning = const <TextModelEntry>[meaningEntry];

  /// Every download and cancel, in its order.
  final List<String> log = <String>[];
  StreamController<TextModelEvent>? _running;

  /// Whether a cancelled download ends only once the test says so; the core ends it before its next chunk.
  bool lingers = false;

  void reset() {
    lingers = false;
    installed = <String, String>{};
    meaning = const <TextModelEntry>[meaningEntry];
    log.clear();
    _running = null;
  }

  @override
  List<TextModelEntry> crateApiKnowledgeKnowledgeMeaningCatalog() => meaning;

  @override
  List<TextModelEntry> crateApiKnowledgeKnowledgeScanCatalog() =>
      const <TextModelEntry>[scanEntry];

  @override
  List<TextModelEntry> crateApiTextModelsTextModelCatalog() =>
      const <TextModelEntry>[talkingEntry];

  @override
  String? crateApiTextModelsTextModelInstalled({
    required TextModelEntry entry,
    required String root,
  }) => installed[entry.file];

  @override
  Stream<TextModelEvent> crateApiTextModelsTextModelDownload({
    required TextModelEntry entry,
    required String root,
  }) {
    log.add('download ${entry.name}');
    if (_running != null) throw StateError('the core loads one at a time');
    return (_running = StreamController<TextModelEvent>()).stream;
  }

  @override
  void crateApiTextModelsTextModelCancel() {
    log.add('cancel');
    if (_running != null && !lingers) fail(TextModelFailureKind.cancelled);
  }

  void progress(int bytes, {int of = meaningBytes}) => _running!.add(
    TextModelEvent(
      kind: TextModelEventKind.progress,
      bytes: BigInt.from(bytes),
      total: BigInt.from(of),
    ),
  );

  void done(String dir) => _end(
    TextModelEvent(
      kind: TextModelEventKind.done,
      bytes: BigInt.from(meaningBytes),
      modelDir: dir,
    ),
  );

  void fail(TextModelFailureKind kind) => _end(
    TextModelEvent(
      kind: TextModelEventKind.failed,
      bytes: BigInt.zero,
      failure: TextModelFailure(kind: kind, message: 'why: ${kind.name}'),
    ),
  );

  /// A panic in the core, which has no kind.
  void breakOff() {
    final StreamController<TextModelEvent> ending = _running!;
    _running = null;
    ending.addError('panic');
  }

  void _end(TextModelEvent event) {
    final StreamController<TextModelEvent> ending = _running!;
    _running = null;
    ending
      ..add(event)
      ..close();
  }
}

/// The store of the meaning's model over [FakeModels]; it ends with the test.
NativeModelStore meaningStore() {
  final NativeModelStore store = NativeModelStore(
    root: () async => '/models/meaning',
    offers: knowledgeMeaningCatalog,
    archiveBytes: const <String, int>{'aa': meaningBytes},
  );
  addTearDown(store.dispose);
  return store;
}

/// The same for the model that reads scanned pages.
NativeModelStore scanStore() {
  final NativeModelStore store = NativeModelStore(
    root: () async => '/models/scans',
    offers: knowledgeScanCatalog,
    archiveBytes: const <String, int>{'cc': scanBytes},
  );
  addTearDown(store.dispose);
  return store;
}
