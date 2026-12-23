import 'package:omni_accelerant/l10n/app_localizations.dart';
import 'package:omni_accelerant/src/rust/api/text.dart';

/// A failed turn's [kind] as a sentence that says what to do; a new kind fails this switch until it has one.
String describeTextFailure(TextFailureKind kind, AppLocalizations l10n) =>
    switch (kind) {
      TextFailureKind.modelLoadFailed => l10n.aiErrorModelLoad,
      TextFailureKind.libraryUnavailable => l10n.aiErrorLibrary,
      TextFailureKind.providerUnavailable => l10n.aiErrorProvider,
      TextFailureKind.endpointUnreachable ||
      TextFailureKind.endpointStatus => l10n.aiErrorEndpoint,
      TextFailureKind.endpointTimedOut => l10n.aiErrorTimedOut,
      TextFailureKind.invalidOptions => l10n.aiErrorInvalid,
      TextFailureKind.tokenizerFailed => l10n.aiErrorTokenizer,
      TextFailureKind.chatTemplateFailed => l10n.aiErrorChatTemplate,
      TextFailureKind.encodeFailed => l10n.aiErrorEncode,
      TextFailureKind.generationFailed => l10n.aiErrorGeneration,
      TextFailureKind.streamLineTooLong => l10n.aiErrorStreamLine,
      TextFailureKind.jsonSchemaUnsupported => l10n.aiErrorJsonSchema,
      TextFailureKind.embeddingsUnsupported => l10n.aiErrorEmbeddings,
      TextFailureKind.contextLengthExceeded => l10n.aiErrorContextLength,
      TextFailureKind.noAnswer => l10n.aiErrorNoAnswer,
    };
