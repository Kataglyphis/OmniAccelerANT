import 'package:material_ui/material_ui.dart';
import 'package:omni_accelerant/Pages/AiPlaygroundPage/files/files_words.dart';
import 'package:omni_accelerant/l10n/app_localizations.dart';
import 'package:omni_accelerant/src/knowledge/knowledge_controller.dart';
import 'package:omni_accelerant/src/knowledge/knowledge_figures.dart';
import 'package:omni_accelerant/src/rust/api/knowledge.dart';

/// How far the reading is, with its pause and its end.
class JobCard extends StatelessWidget {
  const JobCard({super.key, required this.reader});

  final KnowledgeController reader;

  /// Whether there is anything to tell; the page leaves the card out otherwise.
  static bool tells(KnowledgeController reader) =>
      reader.running != null ||
      reader.sources.toRead > 0 && (reader.stopped || reader.leftAlone > 0);

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = AppLocalizations.of(context)!;
    if (reader.running case final KnowledgeJob job) {
      final int? left = job.secondsLeft;
      return _card(
        context,
        <String>[
          _words(l10n, job),
          if (left != null && job.job != KnowledgeJobKind.look)
            timeLeftWords(left, l10n),
        ].join(', '),
        <Widget>[
          LinearProgressIndicator(value: _share(job)),
          if (_note(l10n, job) case final String note)
            Text(note, style: Theme.of(context).textTheme.bodySmall),
        ],
        _buttons(l10n, job),
      );
    }
    final int unread = reader.sources.toRead;
    if (reader.stopped) {
      return _card(
        context,
        l10n.filesStopped(unread),
        const <Widget>[],
        _goOn(l10n.filesReadOn),
      );
    }
    return reader.triesAgain
        ? _card(context, l10n.filesTooNew(unread), const <Widget>[], null)
        : _card(
            context,
            l10n.filesLeftAlone(unread),
            const <Widget>[],
            _goOn(l10n.filesTryAgain),
          );
  }

  Widget _goOn(String words) =>
      FilledButton(onPressed: reader.goOn, child: Text(words));

  /// From this width on, for text of the usual size, the buttons stand beside the words: a lower card leaves the
  /// conversation below it more of the window.
  static const double _wide = 600;

  static Widget _card(
    BuildContext context,
    String words,
    List<Widget> below,
    Widget? buttons,
  ) => Card(
    child: Padding(
      padding: const EdgeInsets.all(16),
      child: LayoutBuilder(
        builder: (BuildContext context, BoxConstraints room) {
          final bool wide =
              room.maxWidth >= MediaQuery.textScalerOf(context).scale(_wide);
          final Widget told = Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            mainAxisSize: MainAxisSize.min,
            spacing: 12,
            children: <Widget>[
              Text(words, style: Theme.of(context).textTheme.titleSmall),
              ...below,
              if (!wide && buttons != null)
                Align(alignment: Alignment.centerLeft, child: buttons),
            ],
          );
          return wide
              ? Row(
                  spacing: 24,
                  children: <Widget>[
                    Expanded(child: told),
                    ?buttons,
                  ],
                )
              : told;
        },
      ),
    ),
  );

  String _words(AppLocalizations l10n, KnowledgeJob job) {
    final int done = job.handled;
    final int? total = job.total;
    return switch (job.job) {
      KnowledgeJobKind.look => l10n.filesCounting(
        nameWords(
          reader.sources
                  .where((KnowledgeSource source) => source.id == job.source)
                  .firstOrNull
                  ?.name ??
              '',
        ),
        done,
      ),
      KnowledgeJobKind.tidy => l10n.filesErasing,
      KnowledgeJobKind.understand when total == null =>
        l10n.filesUnderstandingSoon,
      _ when total == null => l10n.filesReadingSoon,
      KnowledgeJobKind.understand when job.state == KnowledgeJobState.paused =>
        l10n.filesUnderstandingRests(done, total),
      KnowledgeJobKind.understand => l10n.filesUnderstanding(done, total),
      KnowledgeJobKind.scans when job.state == KnowledgeJobState.paused =>
        l10n.filesScansRests(done, total),
      KnowledgeJobKind.scans => l10n.filesScansDone(done, total),
      KnowledgeJobKind.read when job.state == KnowledgeJobState.paused =>
        l10n.filesResting(done, total),
      KnowledgeJobKind.read => l10n.filesReading(done, total),
    };
  }

  /// Null draws a bar that only moves; a rest stands still.
  static double? _share(KnowledgeJob job) => switch (job) {
    KnowledgeJob(:final int handled, :final int total) when total > 0 =>
      (handled / total).clamp(0, 1),
    KnowledgeJob(state: KnowledgeJobState.running) => null,
    _ => 0,
  };

  String? _note(AppLocalizations l10n, KnowledgeJob job) => switch (job.job) {
    KnowledgeJobKind.look => l10n.filesReadsNothingYet,
    KnowledgeJobKind.tidy => null,
    _ => l10n.filesGoesOn,
  };

  Widget _buttons(AppLocalizations l10n, KnowledgeJob job) {
    final bool rests = job.state == KnowledgeJobState.paused;
    return Wrap(
      spacing: 8,
      runSpacing: 8,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: <Widget>[
        if (job.job != KnowledgeJobKind.look &&
            job.job != KnowledgeJobKind.tidy)
          OutlinedButton.icon(
            onPressed: () => reader.pause(paused: !rests),
            icon: Icon(rests ? Icons.play_arrow : Icons.pause),
            label: Text(rests ? l10n.filesGoOn : l10n.filesPause),
          ),
        if (job.job != KnowledgeJobKind.tidy)
          TextButton.icon(
            onPressed: reader.stop,
            icon: const Icon(Icons.stop),
            label: Text(l10n.filesStop),
          ),
      ],
    );
  }
}
