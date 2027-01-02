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
import 'package:url_launcher/link.dart';

/// What Google asks of everybody who uses its model.
final Uri _rulesOfUse = Uri.parse(
  'https://ai.google.dev/gemma/prohibited_use_policy',
);

/// The switch of the search by meaning.
class MeaningSection extends StatelessWidget {
  const MeaningSection({super.key, required this.reader});

  final KnowledgeController reader;

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = AppLocalizations.of(context)!;
    return ModelSection(
      name: 'filesMeaning',
      title: l10n.filesMeaning,
      what: l10n.filesMeaningWhat,
      model: reader.meaningModel,
      step: reader.meaningStep,
      onTurn: (bool on) => reader.setMeaning(on: on).ignore(),
      again: l10n.filesMeaningAgain,
      time: _time(l10n),
      origin: _origin(context, l10n),
      mayErase: !reader.opensAnew,
      used: (Press press) => _used(context, l10n, press),
    );
  }

  /// How long the preparing takes. While files are still being read nobody knows how many pieces of text there will be.
  String _time(AppLocalizations l10n) {
    final int passages = reader.meaning?.passages ?? 0;
    return passages == 0 || reader.sources.toRead > 0
        ? l10n.filesMeaningTimeLong
        : l10n.filesMeaningTime(takesWords(preparingSeconds(passages), l10n));
  }

  Widget _origin(BuildContext context, AppLocalizations l10n) => ModelOrigin(
    words: l10n.filesMeaningFrom,
    onLicence: () => context.go(openSourceLicensesRoute),
    more: <Widget>[
      Link(
        uri: _rulesOfUse,
        target: LinkTarget.blank,
        builder: (_, FollowLink? follow) => TextButton.icon(
          onPressed: follow,
          icon: const Icon(Icons.open_in_new, size: 18),
          label: Text(l10n.filesMeaningRules),
        ),
      ),
    ],
  );

  List<Widget> _used(
    BuildContext context,
    AppLocalizations l10n,
    Press press,
  ) => <Widget>[
    if (reader.meaningFailure case final KnowledgeFailure failure)
      _broken(l10n, failure, press)
    else
      ?_state(l10n),
    if (reader.meaningByOllama && reader.meaningModel.entry != null)
      Text(
        l10n.filesMeaningOllama,
        style: Theme.of(context).textTheme.bodySmall,
      ),
  ];

  Widget _broken(AppLocalizations l10n, KnowledgeFailure failure, Press press) {
    // Whatever the model said, the person can only start it again or, if it is the app's own, fetch it anew.
    final bool ofModel =
        reader.withoutModel ||
        failure.kind == KnowledgeFailureKind.model ||
        failure.kind == KnowledgeFailureKind.meaningFails;
    final bool isOwn = ofModel && !reader.meaningByOllama;
    return brokenModel(
      l10n,
      isOwn
          ? l10n.filesMeaningBroken
          : ofModel
          ? l10n.filesFailMeaning
          : describeKnowledgeFailure(failure, l10n),
      again: press(reader.goOn),
      renew: press(reader.renewMeaning),
      isOwn: isOwn,
    );
  }

  /// How far the preparing is; the card of the running job has the figures and the time.
  Widget? _state(AppLocalizations l10n) {
    final KnowledgeMeaning? meaning = reader.meaning;
    if (reader.running case KnowledgeJob(
      job: KnowledgeJobKind.understand,
      :final KnowledgeJobState state,
    )) {
      // The card of the job says that it rests.
      return state == KnowledgeJobState.paused
          ? null
          : modelNotice(l10n.filesMeaningMaking, icon: Icons.hourglass_empty);
    }
    if (meaning == null) return null;
    // Before the first file is read nothing waits, and nothing is prepared either.
    final bool some = meaning.passages > 0;
    if (some && meaning.state == KnowledgeMeaningState.ready) {
      return modelNotice(
        l10n.filesMeaningReady,
        icon: Icons.check,
        tone: StatusTone.success,
      );
    }
    if (some && reader.stopped) {
      return modelNotice(
        l10n.filesMeaningHeld(
          meaning.state == KnowledgeMeaningState.otherModel
              ? 0
              : meaning.understood + meaning.failed,
          meaning.passages,
        ),
        icon: Icons.pause,
        actions: <Widget>[
          TextButton(onPressed: reader.goOn, child: Text(l10n.filesGoOn)),
        ],
      );
    }
    return reader.sources.toRead > 0
        ? modelNotice(
            l10n.filesMeaningAfterReading,
            icon: Icons.hourglass_empty,
          )
        : null;
  }
}
