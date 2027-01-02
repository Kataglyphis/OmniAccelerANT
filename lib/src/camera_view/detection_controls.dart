import 'package:anthology/Widgets/Detection/class_names.dart';
import 'package:material_ui/material_ui.dart';

import 'package:omni_accelerant/l10n/app_localizations.dart';
import 'package:omni_accelerant/src/camera_view/detection_settings.dart';

/// The one threshold slider and class filter every camera offers, over a [DetectionSettings].
class DetectionControls extends StatefulWidget {
  const DetectionControls({
    super.key,
    required this.settings,
    required this.labels,
    this.classesEnabled = true,
    this.alignment = WrapAlignment.center,
    this.onChanged,
  });

  final DetectionSettings settings;

  /// Class names by id; the filter offers each one.
  final List<String> labels;

  /// The native core takes classes only at a start, so its view locks the filter while it runs.
  final bool classesEnabled;

  /// Under a picture they are centred, beside one they start at its edge.
  final WrapAlignment alignment;

  /// Called after the view's own controls changed [settings]; a view that filters live redraws.
  final VoidCallback? onChanged;

  @override
  State<DetectionControls> createState() => _DetectionControlsState();
}

class _DetectionControlsState extends State<DetectionControls> {
  @override
  void initState() {
    super.initState();
    widget.settings.addListener(_rebuild);
  }

  @override
  void didUpdateWidget(DetectionControls old) {
    super.didUpdateWidget(old);
    if (!identical(old.settings, widget.settings)) {
      old.settings.removeListener(_rebuild);
      widget.settings.addListener(_rebuild);
    }
  }

  @override
  void dispose() {
    widget.settings.removeListener(_rebuild);
    super.dispose();
  }

  // The agent's acts change the settings from outside; the controls show what it set.
  void _rebuild() {
    if (mounted) setState(() {});
  }

  void _remember({double? scoreThreshold, List<int>? classes}) {
    setState(
      () => widget.settings.remember(
        scoreThreshold: scoreThreshold,
        classes: classes,
      ),
    );
    widget.onChanged?.call();
  }

  void _toggle(int id, bool keep) {
    final classes = <int>{...widget.settings.classes};
    keep ? classes.add(id) : classes.remove(id);
    _remember(classes: classes.toList()..sort());
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final settings = widget.settings;
    final classes = settings.classes;
    final threshold = settings.scoreThreshold.clamp(0.05, 0.95).toDouble();
    return Wrap(
      spacing: 12,
      runSpacing: 8,
      alignment: widget.alignment,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: <Widget>[
        MenuAnchor(
          menuChildren: <Widget>[
            MenuItemButton(
              key: const ValueKey<String>('classAll'),
              closeOnActivate: false,
              onPressed: () => _remember(classes: const <int>[]),
              child: Text(l10n.classesAll),
            ),
            for (final (int id, String name) in widget.labels.indexed)
              CheckboxMenuButton(
                closeOnActivate: false,
                value: classes.contains(id),
                onChanged: (bool? keep) => _toggle(id, keep ?? false),
                child: Text(_named(name)),
              ),
          ],
          builder: (context, menu, _) => OutlinedButton.icon(
            key: const ValueKey<String>('classPicker'),
            icon: const Icon(Icons.filter_list),
            label: Text(_classLabel(l10n, classes)),
            onPressed: widget.classesEnabled && widget.labels.isNotEmpty
                ? () => menu.isOpen ? menu.close() : menu.open()
                : null,
          ),
        ),
        Row(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            Text(l10n.thresholdLabel),
            Flexible(
              child: SizedBox(
                width: 200,
                child: Slider(
                  key: const ValueKey<String>('thresholdSlider'),
                  value: threshold,
                  min: 0.05,
                  max: 0.95,
                  divisions: 18,
                  label: threshold.toStringAsFixed(2),
                  onChanged: (double v) => _remember(scoreThreshold: v),
                ),
              ),
            ),
          ],
        ),
      ],
    );
  }

  String _named(String label) =>
      className(label, Localizations.localeOf(context).languageCode);

  // One class reads as its name, several as their count, none as every class.
  String _classLabel(AppLocalizations l10n, List<int> classes) =>
      switch (classes) {
        [] => l10n.classesAll,
        [final id] when id >= 0 && id < widget.labels.length => _named(
          widget.labels[id],
        ),
        _ => l10n.classCount(classes.length),
      };
}
