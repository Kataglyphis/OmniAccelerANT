import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:omni_accelerant/l10n/app_localizations.dart';
import 'package:omni_accelerant/Pages/StreamPage/poll_gate.dart';

/// Where the stream is; the view shows it over the video until [streaming].
enum WebRTCStage {
  /// Waiting for the signalling WebSocket to connect.
  connecting,

  /// Connected to signalling, but no producer to consume yet.
  waitingForProducer,

  /// A consumer session is open and the peer connection is being negotiated.
  negotiating,

  /// Frames are arriving.
  streaming,

  /// The last session failed; [WebRTCStreamController.detail] says why, and a retry follows.
  failed,
}

/// What the signalling server reports; gstwebrtc-api implements it on web, fakes in tests.
/// What the browser made of the stream over the last report: frames per second, dropped
/// frames so far and the picture's size. The page's stats panel shows it.
@immutable
class PlaybackStats {
  const PlaybackStats({
    required this.fps,
    required this.dropped,
    required this.width,
    required this.height,
  });

  final double fps;
  final int dropped;
  final int width;
  final int height;
}

abstract class SignallingClient {
  /// Registers the callbacks, once per client, for the page's lifetime.
  void listen({
    required void Function() connected,
    required void Function() disconnected,
    required void Function(String producerId) producerAdded,
    required void Function(String producerId) producerRemoved,
  });

  /// The producers announced so far.
  List<String> availableProducers();

  /// Drops the signalling connection and opens a new one; `disconnected`, then `connected`, follow.
  void reconnect();

  /// How long the client waits before its own next attempt after a drop; set inside `disconnected`.
  void retryAfter(int ms);

  /// A session on [producerId], or `null` when the client refuses one.
  ConsumerSessionHandle? openSession(
    String producerId, {
    required void Function() streaming,
    required void Function() failed,
  });
}

/// One consumer session, as [SignallingClient.openSession] hands it out.
abstract class ConsumerSessionHandle {
  /// Starts the peer connection; `false` when it could not start.
  bool connect();

  void close();
}

/// The stream's state for the whole page, so a view that remounts finds it as it was.
///
/// A view [attach]es while it shows the stream and [detach]es when it goes. The
/// session outlives the last view for [keepAlive], so a language or theme change
/// keeps the picture; after that the next view opens a new session from the
/// producers the client already knows, without waiting for an event that fired
/// before it existed.
class WebRTCStreamController extends ChangeNotifier {
  WebRTCStreamController(
    this._client, {
    required this.reconnectionTimeoutMs,
    this.producerId,
    this.keepAlive = const Duration(seconds: 30),
    this.retryAfter = const Duration(seconds: 3),
    this.hiddenGrace = const Duration(seconds: 60),
    this.negotiationTimeout = const Duration(seconds: 15),
  }) {
    _client.listen(
      connected: _onConnected,
      disconnected: _onDisconnected,
      producerAdded: (_) => _ensureSession(),
      producerRemoved: _onProducerRemoved,
    );
  }

  final SignallingClient _client;

  /// Signalling drops in a row; past three the client's own retry waits longer ([backoffDelay]).
  int _drops = 0;

  /// The signalling client's retry interval, for the message after a dropped connection.
  final int reconnectionTimeoutMs;

  /// Consume only this producer; `null` takes the first one announced.
  final String? producerId;

  /// How long a session stays open with no view attached.
  final Duration keepAlive;

  /// How long after a failed session the next one is tried.
  final Duration retryAfter;

  /// How long the browser tab may be hidden before the session closes; ObservANT encodes per viewer.
  final Duration hiddenGrace;

  /// A session without a first frame after this rebuilds the signalling connection.
  final Duration negotiationTimeout;

  WebRTCStage _stage = WebRTCStage.connecting;
  String Function(AppLocalizations l10n)? _detail;
  bool _connected = false;
  int _views = 0;
  bool _hidden = false;

  /// The tab stayed hidden past [hiddenGrace], which closed the session; its socket may be dead since.
  bool _closedWhileHidden = false;

  /// The latest [PlaybackStats], from [reportPlayback]; `null` before two reports.
  final ValueNotifier<PlaybackStats?> playback = ValueNotifier<PlaybackStats?>(
    null,
  );
  (int, DateTime)? _lastPlayback;

  /// Frame counts in a row, one every [WebRTCStreamController.reportFrames] call, that did not move.
  static const int _stalledReports = 5;
  int? _lastFrames;
  int _unchangedReports = 0;
  Timer? _negotiationTimer;

  /// Sessions in a row that brought no picture. One may be a dead socket; from the second on the network is to blame.
  int _withoutPicture = 0;
  bool _rebuilding = false;
  bool get _pictureBlocked => _withoutPicture >= 2;
  ConsumerSessionHandle? _session;
  String? _sessionProducer;
  Object? _sessionToken;
  Timer? _closeTimer;
  Timer? _retryTimer;

  WebRTCStage get stage => _stage;

  /// The reason behind [stage], localized at render time; `null` means the stage's default.
  String Function(AppLocalizations l10n)? get detail => _detail;

  /// A view shows the stream: it gets the open session, or a new one at once.
  void attach() {
    _views++;
    // In a hidden tab the pending close stands: the view shows nobody anything.
    if (!_hidden) {
      _closeTimer?.cancel();
      _closeTimer = null;
    }
    _ensureSession();
  }

  /// The browser hid or showed the tab: hidden for [hiddenGrace], the session closes, and showing it opens one again.
  void pageHidden(bool hidden) {
    if (hidden == _hidden) return;
    _hidden = hidden;
    _closeTimer?.cancel();
    // Shown again without a view, the keep-alive that hiding replaced runs anew, or the session never closes.
    final Duration? idle = hidden
        ? hiddenGrace
        : (_views == 0 ? keepAlive : null);
    _closeTimer = idle == null ? null : Timer(idle, _closeIdleSession);
    if (hidden) return;
    // A sleeping laptop or a changed Wi-Fi leaves a socket that looks open and carries nothing.
    if (_closedWhileHidden) {
      _closedWhileHidden = false;
      _client.reconnect();
      return;
    }
    _ensureSession();
  }

  /// The video's decoded-frame count, which the view reports every 2 s. A count that stops while
  /// streaming is media that died unnoticed, with the camera restarted behind a dead socket.
  void reportFrames(int total) {
    if (_stage != WebRTCStage.streaming || _hidden) {
      _lastFrames = null;
      _unchangedReports = 0;
      return;
    }
    _unchangedReports = total == _lastFrames ? _unchangedReports + 1 : 0;
    _lastFrames = total;
    if (_unchangedReports < _stalledReports) return;
    _lastFrames = null;
    _unchangedReports = 0;
    _closeSession();
    _client.reconnect();
  }

  /// The video's counters at [at]: two reports give the frames per second between them.
  void reportPlayback({
    required int totalFrames,
    required int droppedFrames,
    required int width,
    required int height,
    required DateTime at,
  }) {
    final previous = _lastPlayback;
    _lastPlayback = (totalFrames, at);
    final elapsed = previous == null
        ? 0
        : at.difference(previous.$2).inMilliseconds;
    // A new session restarts the counters; a negative difference is that, not a rate.
    if (previous == null || elapsed <= 0 || totalFrames < previous.$1) return;
    playback.value = PlaybackStats(
      fps: (totalFrames - previous.$1) * 1000 / elapsed,
      dropped: droppedFrames,
      width: width,
      height: height,
    );
  }

  /// A view shows the stream in a tab the user can see.
  bool get _wanted => _views > 0 && !_hidden;

  /// A view went away; with none left, the session closes after [keepAlive].
  void detach() {
    if (_views == 0) return;
    _views--;
    if (_views == 0) {
      _closeTimer?.cancel();
      _closeTimer = Timer(keepAlive, _closeIdleSession);
    }
  }

  void _closeIdleSession() {
    _closeTimer = null;
    if (_wanted) return;
    _closedWhileHidden = _hidden;
    _retryTimer?.cancel();
    _retryTimer = null;
    _closeSession();
    _set(_connected ? WebRTCStage.waitingForProducer : WebRTCStage.connecting);
  }

  void _onConnected() {
    _connected = true;
    _drops = 0;
    _client.retryAfter(reconnectionTimeoutMs);
    if (_stage == WebRTCStage.connecting) _set(WebRTCStage.waitingForProducer);
    _ensureSession();
  }

  void _onDisconnected() {
    _connected = false;
    _retryTimer?.cancel();
    _retryTimer = null;
    _closeSession();
    // Drops in a row with no connect between: with no server behind the page the socket is tried about once a minute.
    _drops++;
    final int wait = backoffDelay(
      Duration(milliseconds: reconnectionTimeoutMs),
      _drops,
    ).inMilliseconds;
    _client.retryAfter(wait);
    // This controller's own new attempt is no lost server: the reason for it stays on the page.
    if (_rebuilding && _pictureBlocked) return;
    _set(WebRTCStage.connecting, (l10n) => l10n.webrtcSignallingLost(wait));
  }

  void _onProducerRemoved(String id) {
    if (_sessionProducer != id) return;
    _closeSession();
    _set(WebRTCStage.waitingForProducer, (l10n) => l10n.webrtcCameraGone);
    _ensureSession();
  }

  /// Opens a session when a view wants one, the client is connected and none is open.
  void _ensureSession() {
    if (!_wanted || !_connected || _session != null) return;
    if (_retryTimer != null) return;
    final String? target = _pickProducer();
    if (target == null) {
      if (_stage != WebRTCStage.waitingForProducer) {
        _set(WebRTCStage.waitingForProducer);
      }
      return;
    }
    final Object token = Object();
    _sessionToken = token;
    final ConsumerSessionHandle? session = _client.openSession(
      target,
      streaming: () {
        if (identical(_sessionToken, token)) {
          _negotiationTimer?.cancel();
          _withoutPicture = 0;
          _set(WebRTCStage.streaming);
        }
      },
      failed: () {
        if (identical(_sessionToken, token)) {
          _failAndRetry((l10n) => l10n.webrtcPeerError);
        }
      },
    );
    if (session == null) {
      _sessionToken = null;
      _failAndRetry((l10n) => l10n.webrtcNoSession(target));
      return;
    }
    _session = session;
    _sessionProducer = target;
    if (_pictureBlocked) {
      _set(WebRTCStage.failed, _noPicture);
    } else {
      _set(WebRTCStage.negotiating);
    }
    _negotiationTimer?.cancel();
    _negotiationTimer = Timer(negotiationTimeout, () {
      if (!identical(_sessionToken, token)) return;
      // No answer, or an answer and never a frame: the socket is dead without knowing it, or ICE found no way.
      _closeSession();
      _withoutPicture++;
      if (!_pictureBlocked) {
        _client.reconnect();
        return;
      }
      _set(WebRTCStage.failed, _noPicture);
      _retryTimer?.cancel();
      _retryTimer = Timer(
        backoffDelay(negotiationTimeout, _withoutPicture),
        () {
          _retryTimer = null;
          _rebuilding = true;
          _client.reconnect();
          _rebuilding = false;
        },
      );
    });
    if (!session.connect()) {
      _failAndRetry((l10n) => l10n.webrtcPeerNotStarted);
    }
  }

  static String _noPicture(AppLocalizations l10n) => l10n.webrtcNoPicture;

  String? _pickProducer() {
    final List<String> available = _client.availableProducers();
    final String? wanted = producerId;
    if (wanted != null) return available.contains(wanted) ? wanted : null;
    return available.isEmpty ? null : available.first;
  }

  void _failAndRetry(String Function(AppLocalizations l10n) why) {
    _closeSession();
    _set(WebRTCStage.failed, why);
    _retryTimer?.cancel();
    _retryTimer = Timer(retryAfter, () {
      _retryTimer = null;
      _ensureSession();
    });
  }

  void _closeSession() {
    _negotiationTimer?.cancel();
    _negotiationTimer = null;
    _sessionToken = null;
    final ConsumerSessionHandle? session = _session;
    _session = null;
    _sessionProducer = null;
    session?.close();
  }

  void _set(
    WebRTCStage stage, [
    String Function(AppLocalizations l10n)? detail,
  ]) {
    if (stage == _stage && detail == null && _detail == null) return;
    _stage = stage;
    _detail = detail;
    notifyListeners();
  }

  @override
  void dispose() {
    _closeTimer?.cancel();
    _negotiationTimer?.cancel();
    _retryTimer?.cancel();
    _closeSession();
    playback.dispose();
    super.dispose();
  }
}
