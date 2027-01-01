import 'package:omni_accelerant/Pages/AiPlaygroundPage/native_model_store.dart';
import 'package:omni_accelerant/src/knowledge/knowledge_host_stub.dart'
    if (dart.library.io) 'package:omni_accelerant/src/knowledge/knowledge_host_io.dart'
    as host;
import 'package:omni_accelerant/src/rust/api/knowledge.dart';
import 'package:omni_accelerant/src/rust/api/text_models.dart';

/// The downloads of OxidANT's `meaning.lock` in bytes, by their SHA-256.
const Map<String, int> meaningArchiveBytes = <String, int>{
  'c3cddda788f50d807e1b7fc6d4f9eabecade54823edaef660ba3580d0743a81e': 283108656,
};

/// The app's own model for the search by meaning. It has a catalog and a folder of its own, so nothing offers it as one
/// that talks.
NativeModelStore meaningModelStore() => NativeModelStore(
  root: host.meaningModelDir,
  offers: knowledgeMeaningCatalog,
  archiveBytes: meaningArchiveBytes,
);

/// How the app names its own [entry] to the core; without a [dir] it is chosen, but not on this computer.
KnowledgeMeaningModel insideModel(TextModelEntry entry, [String? dir]) =>
    KnowledgeMeaningModel(baseUrl: '', model: entry.name, modelDir: dir);

extension InsideModel on KnowledgeMeaningModel {
  /// Whether the model runs in the app itself; otherwise Ollama runs it.
  bool get isInside => baseUrl.isEmpty;
}

/// How far the one switch of the search by meaning is.
enum MeaningStep {
  off,

  /// The person wants it, and the app's own model is not on this computer.
  offered,
  fetching,

  /// The index is prepared with a model, or done.
  used,
}

/// About how many seconds a fast computer takes to prepare [passages]. Four threads, the most that the core takes, did 10
/// of them a second on a Ryzen 9 9950X (2027-01-01), and few computers are faster.
int preparingSeconds(int passages) => (passages / 10).round();

/// The room that the download of [bytes] takes until it is unpacked: the archive, and its content of 1.23 times that.
int roomToUnpack(int bytes) => (bytes * 2.3).round();
