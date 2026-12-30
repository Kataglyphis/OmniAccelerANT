import 'package:omni_accelerant/src/rust/api/knowledge.dart';

/// The figures of one source, or of several together.
extension KnowledgeFigures on Iterable<KnowledgeSource> {
  Iterable<KnowledgeCount> get _counts =>
      expand((KnowledgeSource source) => source.counts);

  int filesIn(KnowledgeFileState state) => _counts
      .where((KnowledgeCount count) => count.state == state)
      .fold(0, (int sum, KnowledgeCount count) => sum + count.files);

  /// What waits in the folders the user wants read.
  int get toRead =>
      where((KnowledgeSource source) => source.approved)
          .filesIn(KnowledgeFileState.waiting);
}

/// How much room the texts of [counts] take at most, the search included. Out of a PDF or an office file comes little
/// text for its size, out of plain text all of it. The search by [meaning] doubles it.
int roomNeeded(Iterable<KnowledgeCount> counts, {bool meaning = false}) =>
    _roomOfTexts(counts) * (meaning ? 2 : 1);

int _roomOfTexts(Iterable<KnowledgeCount> counts) => counts
    .where((KnowledgeCount count) => count.state == KnowledgeFileState.waiting)
    .fold(
      // The index is never smaller than this.
      1000000,
      (int sum, KnowledgeCount count) =>
          sum + (count.bytes.toInt() * _share(count.kind)).round(),
    );

double _share(KnowledgeFileKind kind) => switch (kind) {
  KnowledgeFileKind.pdf => 0.15,
  KnowledgeFileKind.office => 0.25,
  KnowledgeFileKind.book => 1,
  KnowledgeFileKind.mail => 1.5,
  KnowledgeFileKind.text || KnowledgeFileKind.data => 2,
  KnowledgeFileKind.photo ||
  KnowledgeFileKind.sound ||
  KnowledgeFileKind.film ||
  KnowledgeFileKind.other => 0,
};
