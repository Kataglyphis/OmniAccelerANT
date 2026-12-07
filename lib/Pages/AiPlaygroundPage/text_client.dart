import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:omni_accelerant/Pages/AiPlaygroundPage/browser_text_model.dart';
import 'package:omni_accelerant/Pages/AiPlaygroundPage/playground_settings.dart';
import 'package:omni_accelerant/Pages/AiPlaygroundPage/web_endpoint_stub.dart'
    if (dart.library.js_interop) 'package:omni_accelerant/Pages/AiPlaygroundPage/web_endpoint.dart'
    as web_endpoint;
import 'package:omni_accelerant/src/rust/api/text.dart';

/// What the playground needs from a language-model backend; widget tests hand it a fake.
abstract class TextClient {
  /// Whether this build runs a model locally: a model directory natively, the mirrored model in the browser.
  bool get localAvailable;

  /// The browser's own model, which the page loads on click; `null` natively.
  BrowserTextModel? get browser;

  /// Streams `piece` events, then one `done`; a failure arrives as a stream error.
  Stream<TextEvent> generate(
    PlaygroundSettings settings,
    List<TextMessage> messages,
  );

  void cancel();
}

/// OxidANT's text bridge natively; on the web the browser's model in the inference worker, or an endpoint over fetch.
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
    final local = browser;
    if (local != null && settings.kind == PlaygroundSourceKind.local) {
      return local.generate(messages, settings.options());
    }
    return kIsWeb
        ? web_endpoint.complete(settings, messages)
        : textGenerate(
            source: settings.source(),
            messages: messages,
            options: settings.options(),
          );
  }

  @override
  void cancel() {
    if (!kIsWeb) return textCancel();
    browser?.cancel();
    web_endpoint.cancel();
  }
}
