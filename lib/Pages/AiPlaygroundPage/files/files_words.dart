import 'package:intl/intl.dart' show Bidi, NumberFormat;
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

/// Why a file in this state is not known by its text; what stands behind an error only the list of a folder knows.
String unreadStateWords(KnowledgeFileState state, AppLocalizations l10n) =>
    switch (state) {
      KnowledgeFileState.waiting => l10n.filesWhyWaiting,
      KnowledgeFileState.empty => l10n.filesWhyEmpty,
      KnowledgeFileState.scan => l10n.filesWhyScan,
      KnowledgeFileState.later => l10n.filesWhyLater,
      KnowledgeFileState.unsupported => l10n.filesWhyUnsupported,
      KnowledgeFileState.tooLarge => l10n.filesWhyTooLarge,
      KnowledgeFileState.locked => l10n.filesWhyLocked,
      KnowledgeFileState.read ||
      KnowledgeFileState.error => l10n.filesWhyFailed,
    };

/// Signs that turn the writing around, and line ends.
final RegExp _turns = RegExp('[\u061C\u200E\u200F\u202A-\u202E\u2066-\u2069]+');
final RegExp _lineEnds = RegExp(r'[\r\n]+');

/// The [name] of a file or a folder as a line can hold it. A hidden sign in it would turn the words after it around, and
/// makes `exe.pdf` of a program; letters from right to left stay together, away from the figures beside them.
String nameWords(String name) {
  final String plain = name.replaceAll(_turns, '').replaceAll(_lineEnds, ' ');
  return Bidi.hasAnyRtl(plain) ? '\u2068$plain\u2069' : plain;
}

/// All that was done after the first search, in one line. A number without a word that was looked for is left to the answer.
String stepsWords(Iterable<KnowledgeStep> steps, AppLocalizations l10n) => steps
    .where(
      (KnowledgeStep step) =>
          step.kind != KnowledgeStepKind.count || step.about.isNotEmpty,
    )
    .map((KnowledgeStep step) => stepWords(step, l10n))
    .join(' · ');

/// What a step after the first search did, and what it looked for.
String stepWords(KnowledgeStep step, AppLocalizations l10n) {
  final String did = switch (step.kind) {
    KnowledgeStepKind.search => l10n.filesStepSearch,
    // The answer begins with the number.
    KnowledgeStepKind.count => l10n.filesStepCount,
    KnowledgeStepKind.list => l10n.filesStepList(step.files),
    KnowledgeStepKind.newest => l10n.filesStepNewest(step.files),
    KnowledgeStepKind.oldest => l10n.filesStepOldest(step.files),
    // The number says where; what was looked for stands in the step before or in the question.
    KnowledgeStepKind.readOn => l10n.filesStepReadOn(step.place ?? 1),
  };
  return step.kind == KnowledgeStepKind.readOn || step.about.isEmpty
      ? did
      : l10n.filesStepAbout(did, nameWords(step.about));
}

/// Why the words of the model are gone from the page; null where the answer keeps them.
String? doubtWords(KnowledgeUnsureReason reason, AppLocalizations l10n) =>
    switch (reason) {
      KnowledgeUnsureReason.saysSo => null,
      KnowledgeUnsureReason.notInSources => l10n.filesNotInSources,
      KnowledgeUnsureReason.fromOrders => l10n.filesFromOrders,
      KnowledgeUnsureReason.otherFits => l10n.filesOtherFits,
    };

/// [bytes] as a person reads a size: megabytes at least, and one decimal only where it says something.
String sizeWords(int bytes, AppLocalizations l10n) {
  if (bytes < 1000000) return l10n.filesUnderMb;
  final (double size, String Function(String) unit) = switch (bytes) {
    < 1000000000 => (bytes / 1e6, l10n.filesMb),
    < 1000000000000 => (bytes / 1e9, l10n.filesGb),
    _ => (bytes / 1e12, l10n.filesTb),
  };
  final String figure = NumberFormat(
    size < 10 ? '#,##0.#' : '#,##0',
    l10n.localeName,
  ).format(size);
  // No line ends between a figure and its unit.
  return unit(figure).replaceAll(' ', '\u00A0');
}

/// How long something of [seconds] takes, as roughly as a guess is: to five minutes, or to the hour.
String takesWords(int seconds, AppLocalizations l10n) => switch (seconds) {
  < 300 => l10n.filesTakesLittle,
  < 5400 => l10n.filesTakesMinutes((seconds / 300).round() * 5),
  < 172800 => l10n.filesTakesHours((seconds / 3600).round()),
  _ => l10n.filesTakesDays((seconds / 86400).round()),
};

/// How long a job still takes, as roughly as it is known.
String timeLeftWords(int seconds, AppLocalizations l10n) => switch (seconds) {
  < 60 => l10n.filesSecondsLeft,
  < 5400 => l10n.filesMinutesLeft((seconds / 60).round()),
  < 172800 => l10n.filesHoursLeft((seconds / 3600).round()),
  _ => l10n.filesDaysLeft((seconds / 86400).round()),
};
