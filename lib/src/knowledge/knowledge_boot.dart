import 'dart:async';
import 'dart:ui' show AppExitResponse;

import 'package:flutter/widgets.dart' show AppLifecycleListener;

import 'package:omni_accelerant/src/knowledge/knowledge_controller.dart';

/// Goes on reading the user's files when the app starts, and ends the reading properly before the app does.
AppLifecycleListener keepReading(KnowledgeController reader) {
  unawaited(reader.resume());
  return AppLifecycleListener(
    onExitRequested: () async {
      await reader.close();
      return AppExitResponse.exit;
    },
  );
}
