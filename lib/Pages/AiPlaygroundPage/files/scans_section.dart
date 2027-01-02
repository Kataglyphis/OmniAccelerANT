import 'package:anthology/Pages/Footer/default_footer_pages.dart'
    show openSourceLicensesRoute;
import 'package:anthology/Widgets/Status/status_widgets.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:omni_accelerant/Pages/AiPlaygroundPage/files/files_words.dart';
import 'package:omni_accelerant/Pages/AiPlaygroundPage/files/model_section.dart';
import 'package:omni_accelerant/l10n/app_localizations.dart';
import 'package:omni_accelerant/src/knowledge/knowledge_controller.dart';
import 'package:omni_accelerant/src/knowledge/knowledge_figures.dart';
import 'package:omni_accelerant/src/knowledge/meaning_model.dart';
import 'package:omni_accelerant/src/rust/api/knowledge.dart';

/// The switch for pages that are only pictures.
class ScansSection extends StatelessWidget {
  const ScansSection({super.key, required this.reader});

  final KnowledgeController reader;

  /// Whether there is anything to switch: nobody without such pages has to think about a model for them.
  static bool tells(KnowledgeController reader) =>
      reader.scanModel.entry != null &&
      (reader.scansWaiting > 0 ||
          reader.scanModel.isOn ||
          reader.scanModel.isHere);

  bool get _reads => reader.running?.job == KnowledgeJobKind.scans;

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = AppLocalizations.of(context)!;
    return ModelSection(
      name: 'filesScans',
      title: l10n.filesScans,
      what: l10n.filesScansWhat(reader.scansWaiting),
      model: reader.scanModel,
      step: reader.scanModel.step,
      onTurn: (bool on) => reader.setScans(on: on).ignore(),
      again: l10n.filesScansAgain,
      time: reader.sources.toRead > 0
          ? l10n.filesScansTimeLong
          : l10n.filesScansTime(
              takesWords(scanSeconds(reader.scansWaiting), l10n),
            ),
      origin: ModelOrigin(
        words: l10n.filesScansFrom,
        onLicence: () => context.go(openSourceLicensesRoute),
      ),
      // Windows deletes no file that the reading still has open.
      mayErase: !_reads,
      used: (Press press) => <Widget>[?_state(l10n, press)],
    );
  }

  /// How far it is; the card of the running job has the figures and the time.
  Widget? _state(AppLocalizations l10n, Press press) {
    if (reader.scanFailure case final KnowledgeFailure failure) {
      final bool isOwn = failure.kind == KnowledgeFailureKind.model;
      return brokenModel(
        l10n,
        isOwn
            ? l10n.filesScansBroken
            : describeKnowledgeFailure(failure, l10n, sources: reader.sources),
        again: press(reader.goOn),
        renew: press(reader.renewScans),
        isOwn: isOwn,
      );
    }
    if (_reads) {
      // The card of the job says that it rests.
      return reader.running?.state == KnowledgeJobState.paused
          ? null
          : modelNotice(l10n.filesScansReading, icon: Icons.hourglass_empty);
    }
    if (reader.sources.toRead > 0 && !reader.stopped) {
      return modelNotice(
        l10n.filesScansAfterReading,
        icon: Icons.hourglass_empty,
      );
    }
    if (reader.scansWaiting == 0) {
      return modelNotice(
        l10n.filesScansReady,
        icon: Icons.check,
        tone: StatusTone.success,
      );
    }
    return modelNotice(
      l10n.filesScansHeld(reader.scansWaiting),
      icon: Icons.pause,
      actions: <Widget>[
        TextButton(onPressed: press(reader.goOn), child: Text(l10n.filesGoOn)),
      ],
    );
  }
}
