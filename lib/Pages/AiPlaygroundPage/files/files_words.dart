import 'package:intl/intl.dart' show NumberFormat;
import 'package:material_ui/material_ui.dart';
import 'package:omni_accelerant/Pages/AiPlaygroundPage/text_failure.dart';
import 'package:omni_accelerant/l10n/app_localizations.dart';
import 'package:omni_accelerant/src/rust/api/knowledge.dart';

/// [failure] as a sentence that says what to do; a new kind fails this switch until it has one.
String describeKnowledgeFailure(
  KnowledgeFailure failure,
  AppLocalizations l10n, {
  Iterable<KnowledgeSource> sources = const <KnowledgeSource>[],
}) => switch (failure.kind) {
  KnowledgeFailureKind.unsupported => l10n.filesFailUnsupported,
  KnowledgeFailureKind.notOpen ||
  KnowledgeFailureKind.internal => l10n.filesFailInternal,
  KnowledgeFailureKind.jobRunning => l10n.filesFailBusy,
  KnowledgeFailureKind.indexBusy => l10n.filesFailOtherProgram,
  KnowledgeFailureKind.indexUnusable => l10n.filesFailUnusable,
  KnowledgeFailureKind.indexInsideSource => l10n.filesFailInside,
  KnowledgeFailureKind.indexOnNetwork => l10n.filesFailNetwork,
  KnowledgeFailureKind.folderMissing => l10n.filesFailFolder,
  KnowledgeFailureKind.sourceOverlaps => l10n.filesFailOverlap(
    sources
            .where((KnowledgeSource source) => source.id == failure.source)
            .firstOrNull
            ?.name ??
        '?',
  ),
  KnowledgeFailureKind.nameTaken => l10n.filesFailName,
  KnowledgeFailureKind.noSuchSource => l10n.filesFailNoSource,
  KnowledgeFailureKind.noSuchFile => l10n.filesFailNoFile,
  KnowledgeFailureKind.sourceChanged => l10n.filesFailChanged,
  KnowledgeFailureKind.diskFull => l10n.filesFailFull,
  KnowledgeFailureKind.storage => l10n.filesFailStorage,
  KnowledgeFailureKind.notThisComputer => l10n.filesModelElsewhere,
  KnowledgeFailureKind.noMeaning => l10n.filesFailNoMeaning,
  KnowledgeFailureKind.meaningChanged => l10n.filesFailMeaningChanged,
  KnowledgeFailureKind.meaningFails => l10n.filesFailMeaning,
  KnowledgeFailureKind.nothingUnderstood => l10n.filesFailNotUnderstood,
  KnowledgeFailureKind.nothingFits => l10n.filesFailTooLong,
  KnowledgeFailureKind.model => switch (failure.text) {
    final kind? => describeTextFailure(kind, l10n),
    null => l10n.filesFailInternal,
  },
};

/// What a person calls this kind of file.
String fileKindWords(KnowledgeFileKind kind, AppLocalizations l10n) =>
    switch (kind) {
      KnowledgeFileKind.pdf => l10n.filesKindPdf,
      KnowledgeFileKind.office => l10n.filesKindOffice,
      KnowledgeFileKind.text => l10n.filesKindText,
      KnowledgeFileKind.mail => l10n.filesKindMail,
      KnowledgeFileKind.book => l10n.filesKindBook,
      KnowledgeFileKind.data => l10n.filesKindData,
      KnowledgeFileKind.photo => l10n.filesKindPhoto,
      KnowledgeFileKind.sound => l10n.filesKindSound,
      KnowledgeFileKind.film => l10n.filesKindFilm,
      KnowledgeFileKind.other => l10n.filesKindOther,
    };

IconData fileKindIcon(KnowledgeFileKind kind) => switch (kind) {
  KnowledgeFileKind.pdf => Icons.picture_as_pdf_outlined,
  KnowledgeFileKind.office => Icons.description_outlined,
  KnowledgeFileKind.text => Icons.notes,
  KnowledgeFileKind.mail => Icons.mail_outline,
  KnowledgeFileKind.book => Icons.menu_book_outlined,
  KnowledgeFileKind.data => Icons.table_rows_outlined,
  KnowledgeFileKind.photo => Icons.photo_outlined,
  KnowledgeFileKind.sound => Icons.graphic_eq,
  KnowledgeFileKind.film => Icons.movie_outlined,
  KnowledgeFileKind.other => Icons.insert_drive_file_outlined,
};

/// Why a file is not found by its text.
String unreadWords(KnowledgeUnreadReason reason, AppLocalizations l10n) =>
    switch (reason) {
      KnowledgeUnreadReason.waiting => l10n.filesWhyWaiting,
      KnowledgeUnreadReason.empty => l10n.filesWhyEmpty,
      KnowledgeUnreadReason.scan => l10n.filesWhyScan,
      KnowledgeUnreadReason.somePages => l10n.filesWhySomePages,
      KnowledgeUnreadReason.later => l10n.filesWhyLater,
      KnowledgeUnreadReason.unsupported => l10n.filesWhyUnsupported,
      KnowledgeUnreadReason.tooLarge => l10n.filesWhyTooLarge,
      KnowledgeUnreadReason.locked => l10n.filesWhyLocked,
      KnowledgeUnreadReason.tooSlow => l10n.filesWhyTooSlow,
      KnowledgeUnreadReason.denied => l10n.filesWhyDenied,
      KnowledgeUnreadReason.crashed => l10n.filesWhyCrashed,
      KnowledgeUnreadReason.broken => l10n.filesWhyBroken,
    };

/// [bytes] as a person reads a size: megabytes at least, and one decimal only where it says something.
String sizeWords(int bytes, AppLocalizations l10n) {
  if (bytes < 1000000) return l10n.filesUnderMb;
  final (double size, String Function(String) unit) = switch (bytes) {
    < 1000000000 => (bytes / 1e6, l10n.filesMb),
    < 1000000000000 => (bytes / 1e9, l10n.filesGb),
    _ => (bytes / 1e12, l10n.filesTb),
  };
  return unit(
    NumberFormat(size < 10 ? '#,##0.#' : '#,##0', l10n.localeName).format(size),
  );
}

/// How long a job still takes, as roughly as it is known.
String timeLeftWords(int seconds, AppLocalizations l10n) => switch (seconds) {
  < 60 => l10n.filesSecondsLeft,
  < 5400 => l10n.filesMinutesLeft((seconds / 60).round()),
  < 172800 => l10n.filesHoursLeft((seconds / 3600).round()),
  _ => l10n.filesDaysLeft((seconds / 86400).round()),
};
