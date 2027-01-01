import 'dart:convert';

import 'package:omni_accelerant/src/knowledge/meaning_model.dart';
import 'package:omni_accelerant/src/rust/api/knowledge.dart';
import 'package:omni_accelerant/src/storage/text_store.dart';

/// What the app keeps about the user's files between two starts; everything with a name in it stays in the index.
class KnowledgeMemory {
  const KnowledgeMemory({this.stopped = false, this.meaning});

  /// The person ended the reading, so no start of the app begins it again.
  final bool stopped;

  /// The model for the search by meaning; null while it is off. The folder of the app's own one is not kept: it holds the
  /// name of the account, and the model may be gone from it.
  final KnowledgeMeaningModel? meaning;

  String encode() => jsonEncode(<String, Object?>{
    'stopped': stopped,
    if (meaning case final KnowledgeMeaningModel model) ...<String, Object?>{
      if (!model.isInside) 'meaningServer': model.baseUrl,
      'meaningModel': model.model,
    },
  });

  static KnowledgeMemory decode(String text) => switch (jsonDecode(text)) {
    final Map<String, Object?> json => KnowledgeMemory(
      stopped: json['stopped'] == true,
      meaning: switch ((json['meaningServer'], json['meaningModel'])) {
        (final String? server, final String model) => KnowledgeMeaningModel(
          baseUrl: server ?? '',
          model: model,
        ),
        _ => null,
      },
    ),
    _ => const KnowledgeMemory(),
  };
}

/// [KnowledgeMemory] in one [TextStore]; a file that cannot be read or written counts as none.
class KnowledgeMemoryStore {
  const KnowledgeMemoryStore(this.text);

  final TextStore text;

  Future<KnowledgeMemory> load() async {
    try {
      final String? saved = await text.read();
      return saved == null
          ? const KnowledgeMemory()
          : KnowledgeMemory.decode(saved);
    } on Object {
      return const KnowledgeMemory();
    }
  }

  Future<void> save(KnowledgeMemory memory) async {
    try {
      await text.write(memory.encode());
    } on Object {
      // The choice then holds until the app ends, which is no reason to stop reading.
    }
  }
}
