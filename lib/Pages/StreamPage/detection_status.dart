import 'dart:async';

import 'package:anthology/Widgets/Status/status_widgets.dart';
import 'package:material_ui/material_ui.dart';
import 'package:intl/intl.dart';
import 'package:omni_accelerant/l10n/app_localizations.dart';
import 'package:omni_accelerant/Pages/CameraSettingsPage/class_labels.dart';
import 'package:omni_accelerant/Pages/StreamPage/observant_health.dart';
import 'package:omni_accelerant/Pages/StreamPage/poll_gate.dart';
import 'package:omni_accelerant/src/camera_view/detection_stats.dart';
import 'package:omni_accelerant/utils/json_utils.dart';
import 'package:url_launcher/link.dart';

/// One visit from `/healthz`'s `detection.recent`: when it arrived, how long it stayed once it had left, and as what.
class Visit {
  const Visit(this.arrived, [this.stayed, this.what]);

  final DateTime arrived;
  final Duration? stayed;

  /// The COCO class it arrived as; a camera before classes names none.
  final String? what;
}

/// What ObservANT's `/healthz` says: its name, whether and when a cat was in view, and its visits.
class DetectionStatus {
  const DetectionStatus({
    required this.name,
    required this.inView,
    this.lastSeen,
    this.visits = 0,
    this.recent = const <Visit>[],
    this.clip,
    this.clips = const <DateTime>[],
    this.problem,
    this.peers = const <String>[],
    this.pixelated = false,
    this.classes = const <String>['cat'],
    this.dark = false,
    this.rotate,
    this.engine,
    this.boxes,
  });

  /// Boxes ObservANT draws into the picture now; `null` from a camera that does not list them.
  final int? boxes;

  /// What runs ObservANT's model, `ort on cpu`; `null` from a camera that does not say.
  final String? engine;

  /// How far the picture is turned clockwise, 0, 90, 180 or 270; `null` from a camera that does not say.
  final int? rotate;

  /// The camera sees black, so nothing can be detected: no IR at night.
  final bool dark;

  /// The COCO classes it watches; an older camera that names none watches cats.
  final List<String> classes;

  /// ObservANT blocks out all but the detected animals (`privacy = "pixelate"`).
  final bool pixelated;

  /// The other ObservANT cameras' origins, as `observant.toml` lists them, for the overview.
  final List<String> peers;

  /// Why the camera is not ok, in ObservANT's words; `null` while it delivers.
  final String? problem;

  final String name;
  final bool inView;
  final DateTime? lastSeen;

  /// Arrivals so far; each one replaces `/arrival.jpg`.
  final int visits;

  /// The latest visits, newest first.
  final List<Visit> recent;

  /// The arrival `/arrival.mp4` shows; a clip is encoded a few seconds after its arrival.
  final DateTime? clip;

  /// Every arrival whose clip `/arrival.mp4?t=` still serves, newest first.
  final List<DateTime> clips;

  /// The clip is of the newest visit, not one before it still waiting to be replaced.
  bool get hasLatestClip =>
      clip != null && recent.isNotEmpty && clip == recent.first.arrived;

  /// The kept clips besides the one the last arrival's picture stands for.
  List<DateTime> get earlierClips => <DateTime>[
    for (final arrived in clips)
      if (!hasLatestClip || arrived != clip) arrived,
  ];

  /// `null` for anything but an ObservANT camera's `/healthz` answer, so other hosts show nothing; one that is
  /// not ok still is one, with its [problem].
  static DetectionStatus? fromHealthz(String body) {
    final health = ObservantHealth.parse(body);
    if (health == null || !health.hasDetection) {
      return null;
    }
    return DetectionStatus(
      dark: health.dark,
      rotate: health.rotate,
      engine: health.engine,
      boxes: switch (health.boxes) {
        final List<Object?> boxes => boxes.length,
        _ => null,
      },
      pixelated: health.pixelated,
      peers: health.peers,
      problem: health.problem,
      name: health.name,
      inView: health.inView,
      classes: health.classes ?? const <String>['cat'],
      lastSeen: health.lastSeen,
      visits: health.visits,
      clip: health.clip,
      clips: health.clips,
      recent: <Visit>[
        for (final visit in health.recent)
          Visit(visit.arrived, visit.stayed, visit.className),
      ],
    );
  }
}

/// What [status] says about the cat in one line, with its icon and tone.
(IconData, StatusTone, String) detectionLine(
  AppLocalizations l10n,
  DetectionStatus status,
  DateTime now,
  String locale,
) {
  final lastSeen = status.lastSeen;
  if (status.inView) {
    // The open visit names what is there; "Cat / Dog in view" only when it does not.
    final open = status.recent.isNotEmpty && status.recent.first.stayed == null
        ? status.recent.first.what
        : null;
    final what = watchedLabel(
      open == null ? status.classes : <String>[open],
      locale.split(RegExp('[_-]')).first,
    );
    return (Icons.pets, StatusTone.success, l10n.detectionInView(what));
  }
  if (status.dark) {
    return (Icons.nights_stay, StatusTone.warning, l10n.detectionTooDark);
  }
  if (lastSeen != null) {
    final when = formatLastSeen(lastSeen, now, locale);
    return (Icons.history, StatusTone.neutral, l10n.detectionLastSeen(when));
  }
  return (
    Icons.visibility_off_outlined,
    StatusTone.neutral,
    l10n.detectionNotSeenYet,
  );
}

/// `14:32` for today, `Oct 11 14:32` for an earlier day, in [locale].
String formatLastSeen(DateTime when, DateTime now, String locale) {
  final today =
      when.year == now.year && when.month == now.month && when.day == now.day;
  return today
      ? DateFormat.Hm(locale).format(when)
      : DateFormat.MMMd(locale).add_Hm().format(when);
}

/// One visit as the status line lists it: `14:32 (3 min)`, or the time alone while it goes on; [named], what came first.
String visitText(
  AppLocalizations l10n,
  Visit visit,
  DateTime now,
  String locale, {
  bool named = false,
}) {
  final time = formatLastSeen(visit.arrived, now, locale);
  final stayed = visit.stayed;
  final text = stayed == null
      ? time
      : l10n.detectionVisitStay(time, stayMinutes(stayed));
  final what = visit.what;
  if (!named || what == null) {
    return text;
  }
  return '${watchedLabel(<String>[what], locale.split(RegExp('[_-]')).first)} $text';
}

/// A stay in whole minutes, `<1` below one.
String stayMinutes(Duration stayed) =>
    stayed.inSeconds < 60 ? '<1' : '${(stayed.inSeconds / 60).round()}';

/// The arrival picture at [url], 240 px wide: the previous one until the next loads, nothing on an error.
Widget arrivalPicture(String url, String label) => Image.network(
  url,
  width: 240,
  semanticLabel: label,
  gaplessPlayback: true,
  errorBuilder: (_, _, _) => const SizedBox.shrink(),
);

String _asGiven(String path) => path;

/// ObservANT's picture (`jpg`) or video (`mp4`) of the arrival at [arrived], as long as it keeps one.
String arrivalPath(String kind, DateTime arrived) =>
    '/arrival.$kind?t=${arrived.millisecondsSinceEpoch ~/ 1000}';

/// ObservANT's name and its cat, polled from `/healthz`; with no ObservANT behind the page, [fallbackName] alone.
class DetectionStatusLine extends StatefulWidget {
  const DetectionStatusLine({
    super.key,
    required this.fetch,
    required this.fallbackName,
    this.interval = const Duration(seconds: 5),
    this.arrivalImage = arrivalPicture,
    this.saveSettings,
    this.observantUrl = _asGiven,
  });

  /// The `/healthz` body, or `null` when nothing answers it.
  final Future<String?> Function() fetch;
  final String fallbackName;
  final Duration interval;

  /// Builds the last arrival's picture from its URL and label; tests swap the network out.
  final Widget Function(String url, String label) arrivalImage;

  /// Posts to ObservANT's `/settings`; with it the picture can be turned right here, as on the Camera page.
  final Future<bool> Function(Map<String, Object> update)? saveSettings;

  /// Where a picture or clip path lives: on the web an explicit ObservANT address replaces the page's origin.
  final String Function(String path) observantUrl;

  @override
  State<DetectionStatusLine> createState() => _DetectionStatusLineState();
}

class _DetectionStatusLineState extends State<DetectionStatusLine> {
  DetectionStatus? _status;
  Timer? _timer;

  /// When an ObservANT camera that answered stopped answering; `null` while it answers.
  DateTime? _unreachableSince;

  /// False while another tab of the bottom bar shows: go_router keeps this page alive behind it.
  bool _visible = true;
  final PollGate _gate = PollGate();

  /// Polls in a row that `/healthz` did not answer; past three the wait grows ([backoffDelay]).
  int _misses = 0;

  @override
  void initState() {
    super.initState();
    unawaited(_pollAndWait());
  }

  /// Polls while the page shows, then waits [backoffDelay] for the next poll.
  Future<void> _pollAndWait() async {
    _timer?.cancel();
    if (_visible) {
      await _gate.run(_poll);
    }
    if (mounted) {
      _timer = Timer(
        backoffDelay(widget.interval, _misses),
        () => unawaited(_pollAndWait()),
      );
    }
  }

  Future<void> _poll() async {
    final body = await fetchOrNull(widget.fetch);
    if (!mounted) {
      return;
    }
    _misses = body == null ? _misses + 1 : 0;
    setState(() {
      if (body == null && _status != null) {
        // It answered before: say since when it is gone, and keep what it said.
        _unreachableSince ??= DateTime.now();
        return;
      }
      _unreachableSince = null;
      _status = body == null ? null : DetectionStatus.fromHealthz(body);
    });
  }

  /// Saves the camera's new rotation, kept on the device, then reads it back so the buttons show it.
  Future<void> _rotate(int rotate) async {
    final messenger = ScaffoldMessenger.maybeOf(context);
    final failed = AppLocalizations.of(context)!.cameraSaveFailed;
    final saved = await widget.saveSettings!(<String, Object>{
      'rotate': rotate,
    });
    if (!mounted) {
      return;
    }
    if (!saved) {
      messenger?.showSnackBar(SnackBar(content: Text(failed)));
    }
    await _poll();
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  /// Notes whether the page shows; back in view, it asks for the cat as it is now, at the short interval again.
  void _follow(bool visible) {
    if (visible && !_visible) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) {
          _misses = 0;
          unawaited(_pollAndWait());
        }
      });
    }
    _visible = visible;
  }

  @override
  Widget build(BuildContext context) {
    _follow(TickerMode.valuesOf(context).enabled);
    final status = _status;
    final named = status != null && status.name.isNotEmpty;
    final title = Text(
      named ? status.name : widget.fallbackName,
      style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
    );
    if (status == null) {
      return title;
    }
    final l10n = AppLocalizations.of(context)!;
    final locale = Localizations.localeOf(context).toString();
    final now = DateTime.now();
    final since = _unreachableSince;
    final (icon, tone, text) = since == null
        ? detectionLine(l10n, status, now, locale)
        : (
            Icons.cloud_off,
            StatusTone.warning,
            l10n.observantUnreachable(formatLastSeen(since, now, locale)),
          );
    final turn = widget.saveSettings == null || since != null
        ? null
        : status.rotate;
    return Column(
      mainAxisSize: MainAxisSize.min,
      spacing: 6,
      children: [
        if (turn == null)
          title
        else
          _TurnableTitle(title: title, turn: turn, onTurn: _rotate),
        if (status.problem case final problem? when since == null)
          StatusLine(
            tone: StatusTone.warning,
            icon: Icons.warning_amber,
            text: l10n.observantProblem(problem),
          ),
        if (since == null)
          DetectionStats(
            count: status.boxes,
            engine: status.engine,
            engineKey: const ValueKey<String>('remoteInferenceProvider'),
          ),
        if (status.pixelated)
          Row(
            mainAxisSize: MainAxisSize.min,
            spacing: 6,
            children: [
              const Icon(Icons.blur_on, size: 18),
              Flexible(child: Text(l10n.observantPixelated)),
            ],
          ),
        StatusLine(tone: tone, icon: icon, text: text),
        if (status.recent.isNotEmpty)
          _RecentVisits(
            // Keyed, so the opened log stays open when a line above it comes or goes.
            key: const ValueKey<String>('recent-visits'),
            status: status,
            now: now,
          ),
        // Keyed by the visit, which ObservANT counts after storing its frame; last_seen moves every run.
        if (status.visits > 0)
          ClipRRect(
            borderRadius: BorderRadius.circular(6),
            child: widget.arrivalImage(
              widget.observantUrl('/arrival.jpg?visit=${status.visits}'),
              l10n.detectionLastArrival,
            ),
          ),
        // Its arrival's own clip, even after a newer visit replaces the picture above.
        if (status.clip case final clip? when status.hasLatestClip)
          Link(
            uri: Uri.parse(widget.observantUrl(arrivalPath('mp4', clip))),
            target: LinkTarget.blank,
            builder: (context, followLink) => TextButton.icon(
              onPressed: followLink,
              icon: const Icon(Icons.play_circle_outline),
              label: Text(l10n.detectionArrivalVideo),
            ),
          ),
        // So an earlier visit's video stays a tap away after a newer one.
        if (status.earlierClips case final clips when clips.isNotEmpty)
          Wrap(
            alignment: WrapAlignment.center,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              Text(
                l10n.detectionEarlierVideos,
                style: Theme.of(context).textTheme.bodySmall,
              ),
              for (final arrived in clips)
                _ClipTile(
                  uri: Uri.parse(
                    widget.observantUrl(arrivalPath('mp4', arrived)),
                  ),
                  picture: widget.arrivalImage(
                    widget.observantUrl(arrivalPath('jpg', arrived)),
                    '',
                  ),
                  time: formatLastSeen(arrived, now, locale),
                ),
            ],
          ),
      ],
    );
  }
}

/// The camera's name between two buttons that turn its picture by a quarter.
class _TurnableTitle extends StatelessWidget {
  const _TurnableTitle({
    required this.title,
    required this.turn,
    required this.onTurn,
  });

  final Widget title;

  /// How far the picture is turned clockwise now, in degrees.
  final int turn;
  final void Function(int turn) onTurn;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Flexible(child: title),
        IconButton(
          key: const Key('rotate-left'),
          icon: const Icon(Icons.rotate_left),
          tooltip: l10n.cameraRotateLeft,
          onPressed: () => onTurn((turn + 270) % 360),
        ),
        IconButton(
          key: const Key('rotate-right'),
          icon: const Icon(Icons.rotate_right),
          tooltip: l10n.cameraRotateRight,
          onPressed: () => onTurn((turn + 90) % 360),
        ),
      ],
    );
  }
}

/// The latest visits in one line; a longer log opens on a tap.
class _RecentVisits extends StatefulWidget {
  const _RecentVisits({super.key, required this.status, required this.now});

  final DetectionStatus status;
  final DateTime now;

  @override
  State<_RecentVisits> createState() => _RecentVisitsState();
}

class _RecentVisitsState extends State<_RecentVisits> {
  static const int _folded = 3;
  bool _all = false;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final locale = Localizations.localeOf(context).toString();
    final visits = widget.status.recent;
    // With one class watched, its name on every visit says nothing.
    final named = widget.status.classes.length > 1;
    final texts = <String>[
      for (final visit in visits.take(_all ? visits.length : _folded))
        visitText(l10n, visit, widget.now, locale, named: named),
    ];
    return Column(
      mainAxisSize: MainAxisSize.min,
      spacing: 6,
      children: [
        Text(
          l10n.detectionRecentVisits(texts.join(' · ')),
          style: Theme.of(context).textTheme.bodySmall,
          textAlign: TextAlign.center,
        ),
        if (visits.length > _folded)
          TextButton(
            onPressed: () => setState(() => _all = !_all),
            child: Text(
              _all
                  ? l10n.detectionFewerVisits
                  : l10n.detectionAllVisits(visits.length),
            ),
          ),
      ],
    );
  }
}

/// An earlier arrival's picture and time, which open its video.
class _ClipTile extends StatelessWidget {
  const _ClipTile({
    required this.uri,
    required this.picture,
    required this.time,
  });

  final Uri uri;
  final Widget picture;
  final String time;

  @override
  Widget build(BuildContext context) => Link(
    uri: uri,
    target: LinkTarget.blank,
    builder: (context, followLink) => InkWell(
      onTap: followLink,
      borderRadius: BorderRadius.circular(6),
      child: Padding(
        padding: const EdgeInsets.all(4),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          spacing: 2,
          children: [
            // The arrival's own picture, so the right video is found at a glance.
            ExcludeSemantics(
              child: ClipRRect(
                borderRadius: BorderRadius.circular(4),
                child: SizedBox(width: 96, height: 72, child: _film(context)),
              ),
            ),
            Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(Icons.play_arrow, size: 16),
                // A screen reader skips the icon; the time alone would not say what plays.
                Text(
                  time,
                  semanticsLabel: AppLocalizations.of(context)!
                      .detectionVideoFrom(time),
                ),
              ],
            ),
          ],
        ),
      ),
    ),
  );

  /// The film icon shows until the picture covers it, and stays where none is kept.
  Widget _film(BuildContext context) => Stack(
    fit: StackFit.expand,
    children: [
      ColoredBox(
        color: Theme.of(context).colorScheme.surfaceContainerHighest,
        child: const Icon(Icons.movie_outlined),
      ),
      FittedBox(fit: BoxFit.cover, clipBehavior: Clip.hardEdge, child: picture),
    ],
  );
}
