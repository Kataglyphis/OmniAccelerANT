import 'package:anthology/Widgets/Status/status_widgets.dart';
import 'package:anthology/Widgets/stage_start.dart';
import 'package:material_ui/material_ui.dart';
import 'package:omni_accelerant/Pages/AiPlaygroundPage/ai_start.dart';
import 'package:omni_accelerant/Pages/AiPlaygroundPage/language_models.dart';
import 'package:omni_accelerant/Pages/AiPlaygroundPage/native_model_store.dart';
import 'package:omni_accelerant/l10n/app_localizations.dart';
import 'package:omni_accelerant/l10n/shared_words.dart';
import 'package:omni_accelerant/src/rust/api/text_models.dart';

/// A failed download's [kind] as a sentence that says what to do; a new kind fails this switch until it has one.
String describeModelFailure(TextModelFailureKind kind, AppLocalizations l10n) =>
    switch (kind) {
      TextModelFailureKind.hashMismatch => l10n.aiModelFailedHash,
      TextModelFailureKind.unreachable ||
      TextModelFailureKind.httpStatus ||
      TextModelFailureKind.truncated => l10n.aiModelFailedNetwork,
      TextModelFailureKind.archive => l10n.aiModelFailedArchive,
      TextModelFailureKind.storage => l10n.aiModelFailedStorage,
      TextModelFailureKind.cancelled => l10n.shared.aiModelFailedCancelled,
      TextModelFailureKind.unsupported ||
      TextModelFailureKind.lock => l10n.aiModelFailedUnsupported,
    };

/// The models for this device with their sizes: download one, follow its progress, and pick the one that answers.
class NativeModelPanel extends StatefulWidget {
  const NativeModelPanel({
    super.key,
    required this.store,
    required this.selected,
    required this.onUse,
    this.onChoose,
    this.forAgent = false,
    this.heading = true,
  });

  final NativeModelStore store;

  /// The directory that answers now; null while something else does, and then nothing is picked unasked.
  final String? selected;

  /// Makes a model's directory the one that answers from this device.
  final void Function(TextModelEntry model, String dir) onUse;

  /// A tap on Download or Use: from now on this device answers, before the model is there.
  final VoidCallback? onChoose;

  /// Lists only the models the agent can work with.
  final bool forAgent;

  /// False under another start's title, as in the agent mode.
  final bool heading;

  @override
  State<NativeModelPanel> createState() => _NativeModelPanelState();
}

class _NativeModelPanelState extends State<NativeModelPanel> {
  @override
  void initState() {
    super.initState();
    // After this frame: loading notifies the page that is building this panel.
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      await widget.store.load();
      if (mounted) _pick();
    });
  }

  @override
  void didUpdateWidget(NativeModelPanel old) {
    super.didUpdateWidget(old);
    // This device was chosen in the settings, with the panel on the page already.
    if (old.selected == null && widget.selected != null) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _pick();
      });
    }
  }

  /// Puts an unpacked model in use when the chosen one is not there; the chosen one again, for the device it needs.
  void _pick() {
    final selected = widget.selected;
    if (selected == null) return;
    final installed = widget.store.installed;
    final ready = offeredModels(
      widget.store.catalog.where(
        (TextModelEntry model) => installed.containsKey(model.file),
      ),
      (TextModelEntry model) => model.name,
    );
    final model =
        ready.where((m) => installed[m.file] == selected).firstOrNull ??
        ready.where((m) => modelCallsTools(m.name)).firstOrNull ??
        ready.firstOrNull;
    if (model != null) widget.onUse(model, installed[model.file]!);
  }

  Future<void> _download(TextModelEntry model) async {
    // Taken before the wait: the download goes on while the page shows another mode, without this panel.
    final use = widget.onUse;
    widget.onChoose?.call();
    final dir = await widget.store.download(model);
    if (dir != null) use(model, dir);
  }

  /// The web's export answers here too, but the other one of its model is smaller; it stays for who has it.
  bool _listed(TextModelEntry model) =>
      (!widget.forAgent || modelCallsTools(model.name)) &&
      (!model.name.endsWith('-web') ||
          widget.store.installed.containsKey(model.file));

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    return AnimatedBuilder(
      animation: widget.store,
      builder: (context, _) {
        final store = widget.store;
        final failure = store.failure;
        final listed = offeredModels(
          store.catalog.where(_listed),
          (model) => model.name,
        );
        return StageStart(
          title: widget.heading ? l10n.shared.aiModelsTitle : null,
          lines: <String>[l10n.aiModelsOnce],
          children: <Widget>[
            // Above the models: below them a phone hides it behind the message field.
            if (failure != null)
              StatusNotice.error(
                describeModelFailure(failure.kind, l10n),
                icon: Icons.error_outline,
                detail: failure.kind == TextModelFailureKind.cancelled
                    ? null
                    : failure.message,
              )
            else if (store.error case final String error)
              StatusNotice.error(
                l10n.aiError(error),
                icon: Icons.error_outline,
              ),
            for (final model in listed)
              _row(
                model,
                l10n,
                // Of one there is nothing to choose; of two exports of the same model the first runs everywhere.
                recommended:
                    listed.length > 1 &&
                    model == listed.first &&
                    modelRecommended(
                      model.name,
                      listed.map((model) => model.name),
                    ),
              ),
          ],
        );
      },
    );
  }

  Widget _row(
    TextModelEntry model,
    AppLocalizations l10n, {
    required bool recommended,
  }) {
    final store = widget.store;
    final size = store.bytesOf(model);
    final dir = store.installed[model.file];
    final running = store.downloading == model.file;
    final all = store.total ?? 0;
    final label = modelLabel(model.name);
    final name = model.name.endsWith('-dml')
        ? l10n.aiModelOnGraphics(label)
        : label;
    final note = modelNote(model.name, l10n);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: 6,
      children: <Widget>[
        if (recommended) const RecommendedMark(),
        Row(
          spacing: 12,
          children: <Widget>[
            Expanded(
              child: Text(
                size == null
                    ? l10n.shared.aiModelSizeUnknown(name)
                    : l10n.aiModelSize(name, (size / 1000000).round()),
              ),
            ),
            if (running)
              TextButton(
                onPressed: store.cancel,
                child: Text(l10n.shared.aiModelCancel),
              )
            else if (dir == null)
              FilledButton.icon(
                onPressed: store.downloading == null
                    ? () => _download(model)
                    : null,
                icon: const Icon(Icons.download),
                label: Text(l10n.shared.aiModelDownload),
              )
            else if (dir == widget.selected)
              Chip(
                avatar: const Icon(Icons.check, size: 18),
                label: Text(l10n.shared.aiModelInUse),
              )
            else
              OutlinedButton(
                onPressed: () {
                  widget.onChoose?.call();
                  widget.onUse(model, dir);
                },
                child: Text(l10n.shared.aiModelUse),
              ),
          ],
        ),
        // Under the button too: beside it a phone leaves room for two words.
        if (note != null)
          Text(note, style: Theme.of(context).textTheme.bodySmall),
        if (running) ...<Widget>[
          LinearProgressIndicator(
            value: all > 0 && !store.ends && !store.unpacks && !store.waits
                ? store.bytes / all
                : null,
          ),
          Text(
            store.ends
                ? l10n.aiModelEnds
                : store.waits
                ? l10n.aiModelWaits
                : store.unpacks
                ? l10n.aiModelUnpacking
                : l10n.shared.aiModelDownloading(
                    (store.bytes / 1000000).round(),
                    store.total == null ? '?' : '${(all / 1000000).round()}',
                  ),
            textAlign: TextAlign.center,
          ),
        ],
      ],
    );
  }
}
