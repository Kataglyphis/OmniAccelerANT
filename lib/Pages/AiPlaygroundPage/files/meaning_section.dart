import 'dart:async';

import 'package:anthology/Pages/Footer/default_footer_pages.dart'
    show openSourceLicensesRoute;
import 'package:anthology/Widgets/Status/status_widgets.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:omni_accelerant/Pages/AiPlaygroundPage/action_notice.dart';
import 'package:omni_accelerant/Pages/AiPlaygroundPage/files/files_words.dart';
import 'package:omni_accelerant/Pages/AiPlaygroundPage/native_model_panel.dart'
    show describeModelFailure;
import 'package:omni_accelerant/Pages/AiPlaygroundPage/native_model_store.dart';
import 'package:omni_accelerant/l10n/app_localizations.dart';
import 'package:omni_accelerant/l10n/shared_words.dart';
import 'package:omni_accelerant/src/knowledge/knowledge_controller.dart';
import 'package:omni_accelerant/src/knowledge/knowledge_figures.dart';
import 'package:omni_accelerant/src/knowledge/meaning_model.dart';
import 'package:omni_accelerant/src/rust/api/knowledge.dart';
import 'package:omni_accelerant/src/rust/api/text_models.dart';
import 'package:url_launcher/link.dart';

/// What Google asks of everybody who uses its model.
final Uri _rulesOfUse = Uri.parse(
  'https://ai.google.dev/gemma/prohibited_use_policy',
);

/// The one switch of the search by meaning, and under it what is still missing or how far it is.
class MeaningSection extends StatefulWidget {
  const MeaningSection({super.key, required this.reader});

  final KnowledgeController reader;

  @override
  State<MeaningSection> createState() => _MeaningSectionState();
}

class _MeaningSectionState extends State<MeaningSection> {
  /// A button waits for what it began. The switch never does: one that is off for a moment loses the keyboard.
  bool _busy = false;

  /// The button of a download is another one while it runs; the keyboard stays with both.
  final FocusNode _download = FocusNode(debugLabel: 'filesMeaningDownload');

  KnowledgeController get _reader => widget.reader;
  NativeModelStore get _models => _reader.models!;

  @override
  void dispose() {
    _download.dispose();
    super.dispose();
  }

  Future<void> _during(Future<Object?> Function() work) async {
    setState(() => _busy = true);
    await work();
    if (mounted) setState(() => _busy = false);
  }

  void _turn(bool on) => unawaited(_reader.setMeaning(on: on));

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = AppLocalizations.of(context)!;
    final List<Widget> below = switch (_reader.meaningStep) {
      MeaningStep.off => _kept(l10n),
      MeaningStep.offered => _offer(l10n),
      MeaningStep.fetching => _progress(l10n),
      MeaningStep.used => _used(l10n),
    };
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        SwitchListTile(
          key: const ValueKey<String>('filesMeaning'),
          title: Text(l10n.filesMeaning),
          subtitle: Text(l10n.filesMeaningWhat),
          value: _reader.meaningOn,
          onChanged: _turn,
        ),
        if (below.isNotEmpty)
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 8),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              spacing: 8,
              children: below,
            ),
          ),
      ],
    );
  }

  static Widget _says(
    String words, {
    IconData icon = Icons.info_outline,
    StatusTone tone = StatusTone.neutral,
    List<Widget> actions = const <Widget>[],
  }) => ActionNotice(
    words: words,
    tone: tone,
    icon: icon,
    live: true,
    actions: actions,
  );

  /// Off, with a model from before: it stays until somebody deletes it.
  List<Widget> _kept(AppLocalizations l10n) => <Widget>[
    if (_reader.modelStays)
      _says(
        l10n.filesMeaningInUse,
        icon: Icons.help_outline,
        tone: StatusTone.warning,
      ),
    if (_reader.ownModelHere)
      Wrap(
        spacing: 8,
        crossAxisAlignment: WrapCrossAlignment.center,
        children: <Widget>[
          Text(
            l10n.filesMeaningKept(
              sizeWords(_models.roomOf(_reader.ownModel!), l10n),
            ),
          ),
          TextButton(
            onPressed: _busy || _reader.opensAnew
                ? null
                : () => _during(_reader.eraseModel),
            child: Text(l10n.filesMeaningErase),
          ),
        ],
      ),
  ];

  List<Widget> _offer(AppLocalizations l10n) {
    final int? bytes = _models.bytesOf(_reader.ownModel!);
    final String size = bytes == null ? '?' : sizeWords(bytes, l10n);
    final String? failed = _failure(l10n);
    final bool isTooFull = _reader.isTooFull;
    return <Widget>[
      if (isTooFull)
        // It names the cause; a download that failed for want of room says only that it was not kept.
        _says(
          l10n.filesMeaningRoom(
            sizeWords(_reader.roomNeeded, l10n),
            sizeWords(_reader.freeBytes!, l10n),
          ),
          icon: Icons.sd_storage_outlined,
          tone: StatusTone.warning,
        )
      else if (failed != null)
        _says(failed, icon: Icons.error_outline, tone: StatusTone.error),
      StatusNotice(
        tone: StatusTone.neutral,
        icon: Icons.download,
        live: true,
        lines: <String>[
          if (_reader.modelMissing && failed == null)
            l10n.filesMeaningAgain(size)
          else
            l10n.filesMeaningNeeds(size),
          _time(l10n),
        ],
      ),
      Wrap(
        spacing: 8,
        runSpacing: 8,
        children: <Widget>[
          FilledButton.icon(
            key: const ValueKey<String>('filesMeaningDownload'),
            focusNode: _download,
            onPressed: () => unawaited(_reader.fetchMeaning()),
            icon: const Icon(Icons.download),
            label: Text(
              // On a full disk it only looks again, until there is room.
              failed == null && !isTooFull
                  ? l10n.shared.aiModelDownload
                  : l10n.filesTryAgain,
            ),
          ),
          TextButton(
            onPressed: () => _turn(false),
            child: Text(l10n.dictationNotNow),
          ),
        ],
      ),
      _origin(l10n),
    ];
  }

  /// Why the last download failed; one that the person stopped did not.
  String? _failure(AppLocalizations l10n) => switch (_models.failure?.kind) {
    TextModelFailureKind.cancelled => null,
    final TextModelFailureKind kind => describeModelFailure(kind, l10n),
    // Its own words are the core's, in English.
    null => _models.error == null ? null : l10n.filesFailInternal,
  };

  /// How long the preparing takes. While files are still being read nobody knows how many pieces of text there will be.
  String _time(AppLocalizations l10n) {
    final int passages = _reader.meaning?.passages ?? 0;
    return passages == 0 || _reader.sources.toRead > 0
        ? l10n.filesMeaningTimeLong
        : l10n.filesMeaningTime(takesWords(preparingSeconds(passages), l10n));
  }

  /// Where the model comes from and what goes with it, as its licence and its publisher ask of whoever passes it on.
  Widget _origin(AppLocalizations l10n) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: <Widget>[
      Text(l10n.filesMeaningFrom, style: Theme.of(context).textTheme.bodySmall),
      Wrap(
        spacing: 8,
        children: <Widget>[
          TextButton(
            onPressed: () => context.go(openSourceLicensesRoute),
            child: Text(l10n.filesMeaningLicence),
          ),
          Link(
            uri: _rulesOfUse,
            target: LinkTarget.blank,
            builder: (_, FollowLink? follow) => TextButton.icon(
              onPressed: follow,
              icon: const Icon(Icons.open_in_new, size: 18),
              label: Text(l10n.filesMeaningRules),
            ),
          ),
        ],
      ),
    ],
  );

  List<Widget> _progress(AppLocalizations l10n) {
    final int all = _models.total ?? 0;
    final int here = _models.bytes;
    int megabytes(int bytes) => (bytes / 1000000).round();
    // What it does while it has no figures.
    final String? step = _models.ends
        ? l10n.aiModelEnds
        : _models.waits
        ? l10n.aiModelWaits
        : _models.unpacks
        ? l10n.aiModelUnpacking
        : null;
    return <Widget>[
      LinearProgressIndicator(
        value: step == null && all > 0 ? here / all : null,
      ),
      // A screen reader says each step, but not each megabyte.
      Semantics(
        liveRegion: step != null,
        child: Text(
          step ??
              l10n.shared.aiModelDownloading(
                megabytes(here),
                all == 0 ? '?' : '${megabytes(all)}',
              ),
        ),
      ),
      if (!_models.ends)
        Text(
          l10n.filesMeaningComing,
          style: Theme.of(context).textTheme.bodySmall,
        ),
      Align(
        alignment: Alignment.centerLeft,
        child: OutlinedButton(
          key: const ValueKey<String>('filesMeaningCancel'),
          focusNode: _download,
          onPressed: _reader.cancelFetch,
          child: Text(l10n.shared.aiModelCancel),
        ),
      ),
    ];
  }

  List<Widget> _used(AppLocalizations l10n) => <Widget>[
    if (_reader.meaningFailure case final KnowledgeFailure failure)
      _broken(l10n, failure)
    else
      ?_state(l10n),
    if (_reader.meaningByOllama && _reader.ownModel != null)
      Text(
        l10n.filesMeaningOllama,
        style: Theme.of(context).textTheme.bodySmall,
      ),
  ];

  Widget _broken(AppLocalizations l10n, KnowledgeFailure failure) {
    // Whatever the model said, the person can only start it again or, if it is the app's own, fetch it anew.
    final bool ofModel =
        _reader.withoutModel ||
        failure.kind == KnowledgeFailureKind.model ||
        failure.kind == KnowledgeFailureKind.meaningFails;
    final bool own = ofModel && !_reader.meaningByOllama;
    return _says(
      own
          ? l10n.filesMeaningBroken
          : ofModel
          ? l10n.filesFailMeaning
          : describeKnowledgeFailure(failure, l10n),
      tone: StatusTone.warning,
      icon: Icons.help_outline,
      actions: <Widget>[
        TextButton(
          onPressed: _busy ? null : () => _during(_reader.goOn),
          child: Text(l10n.filesTryAgain),
        ),
        if (own)
          TextButton(
            onPressed: _busy ? null : () => _during(_reader.renewMeaning),
            child: Text(l10n.filesMeaningRenew),
          ),
      ],
    );
  }

  /// How far the preparing is; the card of the running job has the figures and the time.
  Widget? _state(AppLocalizations l10n) {
    final KnowledgeMeaning? meaning = _reader.meaning;
    if (_reader.running case KnowledgeJob(
      job: KnowledgeJobKind.understand,
      :final KnowledgeJobState state,
    )) {
      // The card of the job says that it rests.
      return state == KnowledgeJobState.paused
          ? null
          : _says(l10n.filesMeaningMaking, icon: Icons.hourglass_empty);
    }
    if (meaning == null) return null;
    // Before the first file is read nothing waits, and nothing is prepared either.
    final bool some = meaning.passages > 0;
    if (some && meaning.state == KnowledgeMeaningState.ready) {
      return _says(
        l10n.filesMeaningReady,
        icon: Icons.check,
        tone: StatusTone.success,
      );
    }
    if (some && _reader.stopped) {
      return _says(
        l10n.filesMeaningHeld(
          meaning.state == KnowledgeMeaningState.otherModel
              ? 0
              : meaning.understood + meaning.failed,
          meaning.passages,
        ),
        icon: Icons.pause,
        actions: <Widget>[
          TextButton(onPressed: _reader.goOn, child: Text(l10n.filesGoOn)),
        ],
      );
    }
    return _reader.sources.toRead > 0
        ? _says(l10n.filesMeaningAfterReading, icon: Icons.hourglass_empty)
        : null;
  }
}
