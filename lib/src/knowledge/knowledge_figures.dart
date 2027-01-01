import 'dart:math' show min;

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

  /// What a reading of those folders left out, each file for a reason of its own.
  int get leftOut =>
      where((KnowledgeSource source) => source.approved)._counts
          .where(
            (KnowledgeCount count) =>
                count.state != KnowledgeFileState.read &&
                count.state != KnowledgeFileState.waiting,
          )
          .fold(0, (int sum, KnowledgeCount count) => sum + count.files);
}

/// How much room the texts of [counts] usually take, the search included; a PDF that is nearly all text takes far more.
int roomNeeded(
  Iterable<KnowledgeCount> counts, {
  bool meaning = false,
  Iterable<KnowledgeFolder> leftOut = const <KnowledgeFolder>[],
}) =>
    (_roomOfTexts(counts) * _shareLeft(counts, leftOut)).round() *
    (meaning ? 2 : 1);

/// The part of the documents that stays without the folders [leftOut]. A folder tells the size of all its files, so in
/// one with photos each document counts with the usual size.
double _shareLeft(
  Iterable<KnowledgeCount> counts,
  Iterable<KnowledgeFolder> leftOut,
) {
  final Iterable<KnowledgeCount> waiting = counts.where(
    (KnowledgeCount count) => count.state == KnowledgeFileState.waiting,
  );
  double bytes = 0;
  int files = 0;
  for (final KnowledgeCount count in waiting) {
    bytes += count.bytes.toDouble();
    files += count.files;
  }
  if (bytes == 0 || files == 0) return 1;
  final double less = leftOut.fold(0, (double sum, KnowledgeFolder folder) {
    final double all = folder.bytes.toDouble();
    return sum +
        (folder.files == folder.documents
            ? all
            : min(all, bytes / files * folder.documents));
  });
  return (1 - less / bytes).clamp(0, 1);
}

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
