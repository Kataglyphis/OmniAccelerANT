import 'dart:async';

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
  late final TextEditingController _path;
  bool _noDialog = false;

  /// Whether the folder in the field was still being added when the reader spoke last.
  late bool _waited;

  KnowledgeController get _reader => widget.reader;

  @override
  void initState() {
    super.initState();
    _path = TextEditingController(text: _reader.adding?.root);
    _waited = _reader.isAdding;
    _reader.addListener(_follow);
  }

  @override
  void dispose() {
    _reader.removeListener(_follow);
    _path.dispose();
    super.dispose();
  }

  /// The end of an adding also reaches a field that was opened after it began.
  void _follow() {
    final bool isTaken = _waited && _reader.adding == null;
    setState(() => _waited = _reader.isAdding);
    if (!isTaken) return;
    _path.clear();
    widget.onTaken?.call();
  }

  Future<void> _choose() async {
    String? chosen;
    try {
      chosen = await FileActionsScope.of(context).pickFolder();
    } on Object {
      if (mounted) setState(() => _noDialog = true);
      return;
    }
    if (chosen != null) _take(chosen);
  }

  void _take(String typed) {
    // Windows copies a path in quotes.
    final String path = typed.trim().replaceAll(RegExp(r'^"|"$'), '');
    if (path.isEmpty || !mounted) return;
    _path.text = path;
    _noDialog = false;
    unawaited(_reader.add(path));
  }

  String? _refusal(AppLocalizations l10n) => switch (_reader.adding?.refusal) {
    _ when _noDialog => l10n.filesFailDialog,
    final KnowledgeFailure refusal => describeKnowledgeFailure(
      refusal,
      l10n,
      sources: _reader.sources,
    ),
    null => null,
  };

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = AppLocalizations.of(context)!;
    final bool waits = _reader.isAdding;
    return Column(
      mainAxisSize: MainAxisSize.min,
      spacing: 16,
      children: <Widget>[
        FilledButton.icon(
          key: const ValueKey<String>('filesChoose'),
          onPressed: waits ? null : _choose,
          icon: const Icon(Icons.folder_open),
          label: Text(l10n.filesChooseFolder),
        ),
        TextField(
          key: const ValueKey<String>('filesPath'),
          controller: _path,
          enabled: !waits,
          autocorrect: false,
          onSubmitted: _take,
          decoration: InputDecoration(
            labelText: l10n.filesPath,
            helperText: l10n.filesPathHelp,
            helperMaxLines: 3,
            errorText: _refusal(l10n),
            errorMaxLines: 6,
            border: const OutlineInputBorder(),
            suffixIcon: IconButton(
              tooltip: l10n.filesTakePath,
              onPressed: waits ? null : () => _take(_path.text),
              icon: const Icon(Icons.arrow_forward),
            ),
          ),
        ),
        // A computer in the network can take a while to wake up.
        if (waits) const LinearProgressIndicator(),
        if (waits && _reader.running?.job == KnowledgeJobKind.tidy)
          Text(l10n.filesErasing),
      ],
    );
  }
}
