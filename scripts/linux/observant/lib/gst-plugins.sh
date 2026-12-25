#!/usr/bin/env bash
# The GStreamer plugins of the ObservANT service, one list for the packages and the Pi bundle; sourced, never run.

# The service's pipelines and webrtcsink's own; without debugutilsbad's errorignore its codec discovery finds none.
# shellcheck disable=SC2034  # read by both packagers
OBSERVANT_GST_PLUGINS=(coreelements app videoconvertscale videorate videofilter videotestsrc rawparse videoparsersbad debugutilsbad
  jpeg png multifile video4linux2 rswebrtc rsrtp webrtc nice dtls srtp sctp rtpmanager rtp vpx isomp4)
