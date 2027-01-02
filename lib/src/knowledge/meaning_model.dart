import 'package:omni_accelerant/Pages/AiPlaygroundPage/native_model_store.dart';
import 'package:omni_accelerant/src/knowledge/knowledge_host_stub.dart'
    if (dart.library.io) 'package:omni_accelerant/src/knowledge/knowledge_host_io.dart'
    as host;
import 'package:omni_accelerant/src/rust/api/knowledge.dart';
import 'package:omni_accelerant/src/rust/api/text_models.dart';

/// The downloads of OxidANT's `meaning.lock` in bytes, by their SHA-256.
const Map<String, int> meaningArchiveBytes = <String, int>{
  'e5946212a2a40777041a30bc56476fb4c79c4b3721e5a041e364382d702b997a': 283093044,
};

/// The app's own model for the search by meaning. It has a catalog and a folder of its own, so nothing offers it as one
/// that talks.
NativeModelStore meaningModelStore() => NativeModelStore(
  root: host.meaningModelDir,
  offers: knowledgeMeaningCatalog,
  archiveBytes: meaningArchiveBytes,
);

/// The same for the scanned pages; their model stands in the same lock.
const Map<String, int> scanArchiveBytes = <String, int>{
  '8dd5f3798b8843c60690a8ff9ef9e022ec85136fda9b8014de1f7636ad5db440': 73276116,
};

/// The app's own model that reads scanned pages.
NativeModelStore scanModelStore() => NativeModelStore(
  root: host.scanModelDir,
  offers: knowledgeScanCatalog,
  archiveBytes: scanArchiveBytes,
);

/// How the app names its own [entry] to the core; without a [dir] it is chosen, but not on this computer.
KnowledgeMeaningModel insideModel(TextModelEntry entry, [String? dir]) =>
    KnowledgeMeaningModel(baseUrl: '', model: entry.name, modelDir: dir);

extension InsideModel on KnowledgeMeaningModel {
  /// Whether the model runs in the app itself; otherwise Ollama runs it.
  bool get isInside => baseUrl.isEmpty;
}

/// About how many seconds a fast computer takes to read [pages] that are only pictures: 1.3 each on a Ryzen 9 9950X
/// (2027-01-02). A graphics card takes a fifth of that.
int scanSeconds(int pages) => (pages * 1.3).round();

/// About how many seconds a fast computer takes to prepare [passages]. Four threads, the most that the core takes, did 10
/// of them a second on a Ryzen 9 9950X (2027-01-01), and few computers are faster.
int preparingSeconds(int passages) => (passages / 10).round();
