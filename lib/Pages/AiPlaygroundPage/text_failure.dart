import 'package:omni_accelerant/l10n/app_localizations.dart';
import 'package:omni_accelerant/l10n/shared_words.dart';
import 'package:omni_accelerant/src/inference/text_engine.dart';
import 'package:omni_accelerant/src/rust/api/text.dart';

/// [failure] as a sentence that says what to do: a missing part of the page has its own, the rest goes by its kind.
String describeFailedTurn(TextFailure failure, AppLocalizations l10n) =>
    failure is MissingPagePart
    ? l10n.aiErrorPagePart
    : describeTextFailure(failure.kind, l10n);

/// A failed turn's [kind] as a sentence that says what to do; a new kind fails this switch until it has one.
String describeTextFailure(TextFailureKind kind, AppLocalizations l10n) =>
    switch (kind) {
      TextFailureKind.modelLoadFailed => l10n.shared.aiErrorModelLoad,
      TextFailureKind.libraryUnavailable => l10n.aiErrorLibrary,
      TextFailureKind.providerUnavailable => l10n.shared.aiErrorProvider,
      TextFailureKind.endpointUnreachable ||
      TextFailureKind.endpointStatus => l10n.shared.aiErrorEndpoint,
      TextFailureKind.endpointTimedOut => l10n.shared.aiErrorTimedOut,
      TextFailureKind.invalidOptions => l10n.shared.aiErrorInvalid,
      TextFailureKind.tokenizerFailed => l10n.aiErrorTokenizer,
      TextFailureKind.chatTemplateFailed => l10n.aiErrorChatTemplate,
      TextFailureKind.encodeFailed => l10n.aiErrorEncode,
      TextFailureKind.generationFailed => l10n.shared.aiErrorGeneration,
      TextFailureKind.streamLineTooLong => l10n.aiErrorStreamLine,
      TextFailureKind.jsonSchemaUnsupported => l10n.aiErrorJsonSchema,
      TextFailureKind.embeddingsUnsupported => l10n.aiErrorEmbeddings,
      TextFailureKind.contextLengthExceeded => l10n.shared.aiErrorContextLength,
      TextFailureKind.noAnswer => l10n.shared.aiErrorNoAnswer,
    };
