import 'package:material_ui/material_ui.dart';

import 'package:omni_accelerant/Pages/StreamPage/camera_peers.dart';
import 'package:omni_accelerant/Pages/StreamPage/detection_status.dart';
import 'package:omni_accelerant/Pages/StreamPage/dev_stats.dart';
import 'package:omni_accelerant/Pages/StreamPage/observant_api.dart';
// Nothing on native; on web the explicit ObservANT address, or the ObservANT that serves the page.
import 'package:omni_accelerant/Pages/StreamPage/observant_api_stub.dart'
    if (dart.library.js_interop) 'package:omni_accelerant/Pages/StreamPage/observant_api_web.dart';
import 'package:omni_accelerant/Pages/StreamPage/visit_questions.dart';
import 'package:omni_accelerant/Pages/StreamPage/visit_stats.dart';
import 'package:omni_accelerant/Pages/StreamPage/webrtc_view_stub.dart'
    if (dart.library.js_interop) 'package:omni_accelerant/Pages/StreamPage/webrtc_view.dart'
    as webrtc_import;

final ObservantApi _observant = createObservantApi();

/// What a page shows of an ObservANT below its picture. ObservANT takes a turned picture and questions only from its
/// own page, so without [own] neither is offered.
List<Widget> observantPanels({required bool own}) => <Widget>[
  DetectionStatusLine(
    fetch: _observant.fetchHealthz,
    fallbackName: 'ObservANT',
    saveSettings: own ? _observant.saveObservantSettings : null,
    observantUrl: observantUrl,
  ),
  VisitStatsPanel(fetch: _observant.fetchVisits),
  if (own)
    VisitQuestionsPanel(
      fetchHealth: _observant.fetchHealthz,
      post: _observant.postToObservant,
      stream: _observant.streamFromObservant,
    ),
  DevStatsPanel(
    fetch: _observant.fetchHealthz,
    playback: webrtc_import.playbackStatsSource,
  ),
  const SizedBox(height: 20),
  CameraPeers(
    fetchOwn: _observant.fetchHealthz,
    fetchFrom: _observant.fetchFrom,
  ),
];
