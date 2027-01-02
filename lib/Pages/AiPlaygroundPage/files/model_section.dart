import 'dart:async';

import 'package:anthology/Widgets/Status/status_widgets.dart';
import 'package:material_ui/material_ui.dart';
import 'package:omni_accelerant/Pages/AiPlaygroundPage/action_notice.dart';
import 'package:omni_accelerant/Pages/AiPlaygroundPage/files/files_words.dart';
import 'package:omni_accelerant/Pages/AiPlaygroundPage/native_model_panel.dart'
    show describeModelFailure;
import 'package:omni_accelerant/Pages/AiPlaygroundPage/native_model_store.dart';
import 'package:omni_accelerant/l10n/app_localizations.dart';
import 'package:omni_accelerant/l10n/shared_words.dart';
import 'package:omni_accelerant/src/knowledge/model_switch.dart';
import 'package:omni_accelerant/src/rust/api/text_models.dart';

/// Turns the work of a button into its press; null while another one of the section still works.
typedef Press = VoidCallback? Function(Future<Object?> Function() work);

/// A notice of a section below its switch; a screen reader says it as it appears.
Widget modelNotice(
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

/// The one switch of something that needs one of the app's own models, and under it what is still missing or how far it is.
class ModelSection extends StatefulWidget {
  const ModelSection({
    super.key,
    required this.name,
    required this.title,
    required this.what,
    required this.model,
    required this.step,
    required this.onTurn,
    required this.again,
    required this.time,
    required this.origin,
    required this.mayErase,
    required this.used,
  });

  /// What the keys of the switch and its buttons begin with.
  final String name;
  final String title;
  final String what;
  final ModelSwitch model;
  final ModelStep step;
  final ValueChanged<bool> onTurn;

  /// Says that a model of this size was here and is not whole any more.
  final String Function(String size) again;

  /// How long the work after the download takes.
  final String time;

  /// Where the model comes from and what goes with it, as its licence asks of whoever passes it on.
  final Widget origin;
  final bool mayErase;

  /// What stands there once the model works.
  final List<Widget> Function(Press press) used;

  @override
  State<ModelSection> createState() => _ModelSectionState();
}

class _ModelSectionState extends State<ModelSection> {
  /// A button waits for what it began. The switch never does: one that is off for a moment loses the keyboard.
  bool _busy = false;

  /// The button of a download is another one while it runs; the keyboard stays with both.
  late final FocusNode _download = FocusNode(
    debugLabel: '${widget.name}Download',
  );

  ModelSwitch get _model => widget.model;
  NativeModelStore get _store => _model.store!;

  @override
  void dispose() {
    _download.dispose();
    super.dispose();
  }

  VoidCallback? _press(Future<Object?> Function() work) =>
      _busy ? null : () => unawaited(_during(work));

  Future<void> _during(Future<Object?> Function() work) async {
    setState(() => _busy = true);
    await work();
    if (mounted) setState(() => _busy = false);
  }

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = AppLocalizations.of(context)!;
    final List<Widget> below = switch (widget.step) {
      ModelStep.off => _kept(l10n),
      ModelStep.offered => _offer(l10n),
      ModelStep.fetching => _progress(l10n),
      ModelStep.used => widget.used(_press),
    };
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        SwitchListTile(
          key: ValueKey<String>(widget.name),
          title: Text(widget.title),
          subtitle: Text(widget.what),
          value: widget.step != ModelStep.off,
          onChanged: widget.onTurn,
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

  /// Off, with a model from before: it stays until somebody deletes it.
  List<Widget> _kept(AppLocalizations l10n) => <Widget>[
    if (_model.stays)
      modelNotice(
        l10n.filesMeaningInUse,
        icon: Icons.help_outline,
        tone: StatusTone.warning,
      ),
    if (_model.isHere)
      Wrap(
        spacing: 8,
        crossAxisAlignment: WrapCrossAlignment.center,
        children: <Widget>[
          Text(
            l10n.filesMeaningKept(
              sizeWords(_store.roomOf(_model.entry!), l10n),
            ),
          ),
          TextButton(
            onPressed: widget.mayErase ? _press(_model.erase) : null,
            child: Text(l10n.filesMeaningErase),
          ),
        ],
      ),
  ];

  List<Widget> _offer(AppLocalizations l10n) {
    final int? bytes = _store.bytesOf(_model.entry!);
    final String size = bytes == null ? '?' : sizeWords(bytes, l10n);
    final String? failed = _failure(l10n);
    final bool isTooFull = _model.isTooFull;
    return <Widget>[
      if (isTooFull)
        // It names the cause; a download that failed for want of room says only that it was not kept.
        modelNotice(
          l10n.filesMeaningRoom(
            sizeWords(_model.roomNeeded, l10n),
            sizeWords(_model.freeBytes!, l10n),
          ),
          icon: Icons.sd_storage_outlined,
          tone: StatusTone.warning,
        )
      else if (failed != null)
        modelNotice(failed, icon: Icons.error_outline, tone: StatusTone.error),
      StatusNotice(
        tone: StatusTone.neutral,
        icon: Icons.download,
        live: true,
        lines: <String>[
          if (_model.isMissing && failed == null)
            widget.again(size)
          else
            l10n.filesMeaningNeeds(size),
          widget.time,
        ],
      ),
      Wrap(
        spacing: 8,
        runSpacing: 8,
        children: <Widget>[
          FilledButton.icon(
            key: ValueKey<String>('${widget.name}Download'),
            focusNode: _download,
            onPressed: () => unawaited(_model.fetch()),
            icon: const Icon(Icons.download),
            label: Text(
              // On a full disk it only looks again, until there is room.
              failed == null && !isTooFull
                  ? l10n.shared.aiModelDownload
                  : l10n.filesTryAgain,
            ),
          ),
          TextButton(
            onPressed: () => widget.onTurn(false),
            child: Text(l10n.dictationNotNow),
          ),
        ],
      ),
      widget.origin,
    ];
  }

  /// Why the last download failed; one that the person stopped did not.
  String? _failure(AppLocalizations l10n) => switch (_store.failure?.kind) {
    TextModelFailureKind.cancelled => null,
    final TextModelFailureKind kind => describeModelFailure(kind, l10n),
    // Its own words are the core's, in English.
    null => _store.error == null ? null : l10n.filesFailInternal,
  };

  List<Widget> _progress(AppLocalizations l10n) {
    final int all = _store.total ?? 0;
    final int here = _store.bytes;
    int megabytes(int bytes) => (bytes / 1000000).round();
    // What it does while it has no figures.
    final String? step = _store.ends
        ? l10n.aiModelEnds
        : _store.waits
        ? l10n.aiModelWaits
        : _store.unpacks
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
      if (!_store.ends)
        Text(
          l10n.filesMeaningComing,
          style: Theme.of(context).textTheme.bodySmall,
        ),
      Align(
        alignment: Alignment.centerLeft,
        child: OutlinedButton(
          key: ValueKey<String>('${widget.name}Cancel'),
          focusNode: _download,
          onPressed: _model.cancel,
          child: Text(l10n.shared.aiModelCancel),
        ),
      ),
    ];
  }
}

/// Where a model comes from, with a way to its licence; [more] stands beside that.
class ModelOrigin extends StatelessWidget {
  const ModelOrigin({
    super.key,
    required this.words,
    required this.onLicence,
    this.more = const <Widget>[],
  });

  final String words;
  final VoidCallback onLicence;
  final List<Widget> more;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: <Widget>[
      Text(words, style: Theme.of(context).textTheme.bodySmall),
      Wrap(
        spacing: 8,
        children: <Widget>[
          TextButton(
            onPressed: onLicence,
            child: Text(AppLocalizations.of(context)!.filesMeaningLicence),
          ),
          ...more,
        ],
      ),
    ],
  );
}

/// Says that something does not run. [renew] fetches the app's own model anew; null where that is not to blame.
Widget brokenModel(
  AppLocalizations l10n,
  String words, {
  required VoidCallback? again,
  required VoidCallback? renew,
  required bool isOwn,
}) => modelNotice(
  words,
  tone: StatusTone.warning,
  icon: Icons.help_outline,
  actions: <Widget>[
    TextButton(onPressed: again, child: Text(l10n.filesTryAgain)),
    if (isOwn)
      TextButton(onPressed: renew, child: Text(l10n.filesMeaningRenew)),
  ],
);
