import 'package:anthology/Widgets/stage_start.dart';
import 'package:anthology/Widgets/Status/status_widgets.dart';
import 'package:material_ui/material_ui.dart';
import 'package:omni_accelerant/Pages/AiPlaygroundPage/native_model_store.dart';
import 'package:omni_accelerant/l10n/app_localizations.dart';
import 'package:omni_accelerant/l10n/shared_words.dart';
import 'package:omni_accelerant/src/rust/api/text_models.dart';

/// A failed download as a sentence, the core's English detail kept behind it; a new kind fails this switch.
String describeModelFailure(TextModelFailure failure, AppLocalizations l10n) {
  final detail = failure.message;
  return switch (failure.kind) {
    TextModelFailureKind.hashMismatch => l10n.aiModelFailedHash(detail),
    TextModelFailureKind.unreachable ||
    TextModelFailureKind.httpStatus ||
    TextModelFailureKind.truncated => l10n.aiModelFailedNetwork(detail),
    TextModelFailureKind.archive => l10n.aiModelFailedArchive(detail),
    TextModelFailureKind.storage => l10n.aiModelFailedStorage(detail),
    TextModelFailureKind.cancelled => l10n.shared.aiModelFailedCancelled,
    TextModelFailureKind.unsupported ||
    TextModelFailureKind.lock => l10n.aiModelFailedUnsupported(detail),
  };
}

/// The lock's models with their sizes: download one, follow its progress, and pick the one the local source runs.
class NativeModelPanel extends StatefulWidget {
  const NativeModelPanel({
    super.key,
    required this.store,
    required this.selected,
    required this.onUse,
    this.heading = true,
  });

  final NativeModelStore store;

  /// The directory the playground runs now.
  final String selected;

  /// Makes a directory the one the playground runs.
  final ValueChanged<String> onUse;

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
      final ready = widget.store.installed.values;
      if (mounted && ready.isNotEmpty && !ready.contains(widget.selected)) {
        widget.onUse(ready.first);
      }
    });
  }

  Future<void> _download(TextModelEntry model) async {
    final dir = await widget.store.download(model);
    if (dir != null && mounted) widget.onUse(dir);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    return AnimatedBuilder(
      animation: widget.store,
      builder: (context, _) {
        final store = widget.store;
        final failure = store.failure;
        return StageStart(
          title: widget.heading ? l10n.shared.aiModelsTitle : null,
          lines: <String>[l10n.shared.aiModelsNote],
          children: <Widget>[
            for (final model in store.catalog) ..._row(model, l10n),
            if (failure != null || store.error != null)
              StatusNotice.error(
                failure != null
                    ? describeModelFailure(failure, l10n)
                    : l10n.aiError(store.error!),
                icon: Icons.error_outline,
              ),
          ],
        );
      },
    );
  }

  List<Widget> _row(TextModelEntry model, AppLocalizations l10n) {
    final store = widget.store;
    final size = store.sizes[model.file];
    final dir = store.installed[model.file];
    final running = store.downloading == model.file;
    return <Widget>[
      Row(
        children: <Widget>[
          Expanded(
            child: Text(
              size == null
                  ? l10n.shared.aiModelSizeUnknown(model.name)
                  : l10n.aiModelSize(model.name, (size / 1000000).round()),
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
              onPressed: () => widget.onUse(dir),
              child: Text(l10n.shared.aiModelUse),
            ),
        ],
      ),
      if (running) ...<Widget>[
        LinearProgressIndicator(
          value: (store.total ?? 0) > 0 ? store.bytes / store.total! : null,
        ),
        Text(
          l10n.shared.aiModelDownloading(
            (store.bytes / 1000000).round(),
            store.total == null ? '?' : '${(store.total! / 1000000).round()}',
          ),
        ),
      ],
    ];
  }
}
