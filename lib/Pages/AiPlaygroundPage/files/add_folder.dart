import 'package:anthology/Media/Files/file_actions.dart';
import 'package:material_ui/material_ui.dart';
import 'package:omni_accelerant/Pages/AiPlaygroundPage/files/files_words.dart';
import 'package:omni_accelerant/l10n/app_localizations.dart';
import 'package:omni_accelerant/src/knowledge/knowledge_controller.dart';
import 'package:omni_accelerant/src/rust/api/knowledge.dart';

/// Takes a folder from the system's dialog, or by its path, which a folder in the network often only has.
class AddFolder extends StatefulWidget {
  const AddFolder({super.key, required this.reader, this.onTaken});

  final KnowledgeController reader;

  /// Called once a folder is taken and its files are being counted.
  final VoidCallback? onTaken;

  @override
  State<AddFolder> createState() => _AddFolderState();
}

class _AddFolderState extends State<AddFolder> {
  final TextEditingController _path = TextEditingController();
  String? _refusal;
  bool _busy = false;

  @override
  void dispose() {
    _path.dispose();
    super.dispose();
  }

  Future<void> _choose() async {
    final AppLocalizations l10n = AppLocalizations.of(context)!;
    String? chosen;
    try {
      chosen = await FileActionsScope.of(context).pickFolder();
    } on Object {
      if (mounted) setState(() => _refusal = l10n.filesFailDialog);
      return;
    }
    if (chosen != null) await _take(chosen);
  }

  Future<void> _take(String typed) async {
    // Windows copies a path in quotes.
    final String path = typed.trim().replaceAll(RegExp(r'^"|"$'), '');
    if (path.isEmpty || !mounted) return;
    final AppLocalizations l10n = AppLocalizations.of(context)!;
    setState(() {
      _busy = true;
      _refusal = null;
    });
    final KnowledgeFailure? refusal = await widget.reader.add(path);
    if (!mounted) return;
    if (refusal == null) _path.clear();
    setState(() {
      _busy = false;
      _refusal = refusal == null
          ? null
          : describeKnowledgeFailure(
              refusal,
              l10n,
              sources: widget.reader.sources,
            );
    });
    if (refusal == null) widget.onTaken?.call();
  }

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = AppLocalizations.of(context)!;
    return Column(
      mainAxisSize: MainAxisSize.min,
      spacing: 16,
      children: <Widget>[
        FilledButton.icon(
          key: const ValueKey<String>('filesChoose'),
          onPressed: _busy ? null : _choose,
          icon: const Icon(Icons.folder_open),
          label: Text(l10n.filesChooseFolder),
        ),
        TextField(
          key: const ValueKey<String>('filesPath'),
          controller: _path,
          enabled: !_busy,
          autocorrect: false,
          onSubmitted: _take,
          decoration: InputDecoration(
            labelText: l10n.filesPath,
            helperText: l10n.filesPathHelp,
            helperMaxLines: 3,
            errorText: _refusal,
            errorMaxLines: 6,
            border: const OutlineInputBorder(),
            suffixIcon: IconButton(
              tooltip: l10n.filesTakePath,
              onPressed: _busy ? null : () => _take(_path.text),
              icon: const Icon(Icons.arrow_forward),
            ),
          ),
        ),
        // A computer in the network can take a while to wake up.
        if (_busy) const LinearProgressIndicator(),
      ],
    );
  }
}
