import 'package:web/web.dart' as web;

import 'package:omni_accelerant/src/boot/host_marker.dart'
    show observantHostMeta, observantHostValue;

/// Whether ObservANT serves this page: its package stamps a meta tag into index.html (TP-W8.7).
bool get servedByObservant =>
    web.document
        .querySelector('meta[name="$observantHostMeta"]')
        ?.getAttribute('content') ==
    observantHostValue;
