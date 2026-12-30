import 'package:material_ui/material_ui.dart';
import 'package:omni_accelerant/Pages/AiPlaygroundPage/files/files_words.dart';
import 'package:omni_accelerant/l10n/app_localizations.dart';
import 'package:omni_accelerant/src/knowledge/knowledge_controller.dart';
import 'package:omni_accelerant/src/rust/api/knowledge.dart';

/// Asks before the app forgets what it read in [source], and says that the files stay.
Future<void> removeFolder(
  BuildContext context,
  KnowledgeController reader,
  KnowledgeSource source,
) async {
  final AppLocalizations l10n = AppLocalizations.of(context)!;
  final bool? wanted = await showDialog<bool>(
    context: context,
    builder: (BuildContext context) => AlertDialog(
      title: Text(l10n.filesRemoveAsk(source.name)),
      content: Text(l10n.filesRemoveWhat),
      actions: <Widget>[
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: Text(MaterialLocalizations.of(context).cancelButtonLabel),
        ),
        FilledButton(
          onPressed: () => Navigator.pop(context, true),
          child: Text(l10n.filesRemove),
        ),
      ],
    ),
  );
  if (wanted ?? false) await reader.remove(source.id);
}

/// Gives [source] another name in the app.
Future<void> renameFolder(
  BuildContext context,
  KnowledgeController reader,
  KnowledgeSource source,
) => showDialog<void>(
  context: context,
  builder: (_) => _RenameDialog(reader: reader, source: source),
);

class _RenameDialog extends StatefulWidget {
  const _RenameDialog({required this.reader, required this.source});

  final KnowledgeController reader;
  final KnowledgeSource source;

  @override
  State<_RenameDialog> createState() => _RenameDialogState();
}

class _RenameDialogState extends State<_RenameDialog> {
  late final TextEditingController _name = TextEditingController(
    text: widget.source.name,
  );
  String? _refusal;

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  Future<void> _rename() async {
    final String name = _name.text.trim();
    if (name.isEmpty) return;
    final AppLocalizations l10n = AppLocalizations.of(context)!;
    final KnowledgeFailure? refusal = await widget.reader.rename(
      widget.source.id,
      name,
    );
    if (!mounted) return;
    if (refusal == null) {
      Navigator.pop(context);
    } else {
      setState(() => _refusal = describeKnowledgeFailure(refusal, l10n));
    }
  }

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = AppLocalizations.of(context)!;
    return AlertDialog(
      title: Text(l10n.filesRename),
      content: TextField(
        controller: _name,
        autofocus: true,
        onSubmitted: (_) => _rename(),
        decoration: InputDecoration(
          labelText: l10n.filesName,
          helperText: l10n.filesRenameWhat,
          helperMaxLines: 3,
          errorText: _refusal,
          errorMaxLines: 3,
        ),
      ),
      actions: <Widget>[
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: Text(MaterialLocalizations.of(context).cancelButtonLabel),
        ),
        FilledButton(onPressed: _rename, child: Text(l10n.filesRename)),
      ],
    );
  }
}
