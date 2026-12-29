import 'package:anthology/Media/copy_text_button.dart';
import 'package:anthology/Widgets/Status/status_widgets.dart';
import 'package:anthology/l10n/anthology_localizations.dart';
import 'package:material_ui/material_ui.dart';
import 'package:omni_accelerant/l10n/app_localizations.dart';
import 'package:omni_accelerant/src/errors/error_file.dart';

/// Opens the errors noted in [file], to read, copy or delete them.
class ErrorReportButton extends StatelessWidget {
  const ErrorReportButton({super.key, required this.file});

  final ErrorFile file;

  @override
  Widget build(BuildContext context) => TextButton.icon(
    onPressed: () => showDialog<void>(
      context: context,
      builder: (BuildContext context) => _ErrorReport(file: file),
    ),
    icon: const Icon(Icons.bug_report_outlined),
    label: Text(AppLocalizations.of(context)!.errorReport),
  );
}

class _ErrorReport extends StatefulWidget {
  const _ErrorReport({required this.file});

  final ErrorFile file;

  @override
  State<_ErrorReport> createState() => _ErrorReportState();
}

class _ErrorReportState extends State<_ErrorReport> {
  late String _notes = widget.file.read();

  void _delete() {
    widget.file.delete();
    setState(() => _notes = widget.file.read());
  }

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = AppLocalizations.of(context)!;
    return AlertDialog(
      title: Text(l10n.errorReport),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          spacing: 16,
          children: <Widget>[
            Text(l10n.errorReportHint),
            if (_notes.isEmpty)
              StatusLine(
                tone: StatusTone.success,
                icon: Icons.check,
                text: l10n.errorReportEmpty,
              )
            else
              SelectableText(
                _notes,
                style: Theme.of(context).textTheme.bodySmall
                    ?.copyWith(fontFamily: 'monospace'),
              ),
          ],
        ),
      ),
      actions: <Widget>[
        if (_notes.isNotEmpty) ...<Widget>[
          TextButton(onPressed: _delete, child: Text(l10n.errorReportDelete)),
          CopyTextButton(
            text: _notes,
            tooltip: l10n.errorReportCopy,
            copiedTooltip: AnthologyLocalizations.of(context)!.copied,
            labelled: true,
          ),
        ],
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: Text(MaterialLocalizations.of(context).closeButtonLabel),
        ),
      ],
    );
  }
}
