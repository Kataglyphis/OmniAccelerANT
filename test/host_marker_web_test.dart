@TestOn('browser')
library;

import 'package:flutter_test/flutter_test.dart';
import 'package:web/web.dart' as web;

import 'package:omni_accelerant/app_target.dart';
import 'package:omni_accelerant/src/boot/host_marker.dart'
    show observantHostMeta, observantHostValue;

void main() {
  test(
    'the page is the board\'s only with ObservANT\'s meta tag (TP-W8.7)',
    () {
      expect(currentAppTarget, AppTarget.web);
      final web.HTMLMetaElement meta = web.HTMLMetaElement()
        ..name = observantHostMeta
        ..content = 'someone-else';
      web.document.head!.append(meta);
      addTearDown(() => meta.remove());
      expect(currentAppTarget, AppTarget.web);
      meta.content = observantHostValue;
      expect(currentAppTarget, AppTarget.board);
    },
  );
}
