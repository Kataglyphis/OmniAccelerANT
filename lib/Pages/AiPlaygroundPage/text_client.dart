import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:omni_accelerant/Pages/AiPlaygroundPage/browser_text_model.dart';
import 'package:omni_accelerant/Pages/AiPlaygroundPage/playground_settings.dart';
import 'package:omni_accelerant/src/inference/text_engine.dart';
import 'package:omni_accelerant/src/rust/api/text.dart';

/// What the playground needs from a language-model backend; widget tests hand it a fake.
abstract class TextClient {
  /// Whether this build runs a model locally: a model directory natively, the mirrored model in the browser.
  bool get localAvailable;

  /// The browser's own model, which the page loads on click; `null` natively.
  BrowserTextModel? get browser;

  /// Streams `piece` events, then one `done` or `failed`; a panic arrives as a stream error.
  Stream<TextEvent> generate(
    PlaygroundSettings settings,
    List<TextMessage> messages,
  );

  void cancel();
}

/// OxidANT's text bridge natively; on the web the inference worker, for the browser's model and for an endpoint.
class DefaultTextClient implements TextClient {
  DefaultTextClient({BrowserTextModel? browser})
    : browser = kIsWeb ? browser ?? BrowserTextModel() : browser;

  @override
  final BrowserTextModel? browser;

  /// False while the bridge is not up, as in widget tests or an APK whose Rust core did not load.
  @override
  bool get localAvailable {
    if (kIsWeb) return true;
    try {
      return textLocalAvailable();
    } on StateError {
      return false;
    }
  }

  @override
  Stream<TextEvent> generate(
    PlaygroundSettings settings,
    List<TextMessage> messages,
  ) {
    final source = settings.source();
    final options = settings.options();
    return switch (browser) {
      final BrowserTextModel worker => worker.generate(
        messages,
        options,
        endpoint: textEndpointOf(source),
      ),
      null => textGenerate(
        source: source,
        messages: messages,
        options: options,
      ),
    };
  }

  @override
  void cancel() => switch (browser) {
    final BrowserTextModel worker => worker.cancel(),
    null => textCancel(),
  };
}
