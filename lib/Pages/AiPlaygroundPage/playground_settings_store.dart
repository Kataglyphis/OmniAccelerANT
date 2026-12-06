import 'dart:convert';

import 'package:omni_accelerant/Pages/AiPlaygroundPage/playground_settings.dart';
import 'package:omni_accelerant/src/storage/text_store.dart';

/// The settings' store name: `ai_playground_settings.json` natively, `omni_accelerant.ai_playground_settings` on the web.
const String playgroundSettingsName = 'ai_playground_settings';

/// Where the playground keeps its settings between runs; the API key never reaches it.
abstract class PlaygroundSettingsStore {
  /// The saved settings, or null when nothing was saved yet.
  Future<PlaygroundSettings?> load();

  Future<void> save(PlaygroundSettings settings);
}

/// The settings as JSON in one [TextStore].
class TextPlaygroundSettingsStore implements PlaygroundSettingsStore {
  TextPlaygroundSettingsStore(this.text);

  final TextStore text;

  @override
  Future<PlaygroundSettings?> load() async {
    final saved = await text.read();
    return saved == null ? null : decodePlaygroundSettings(saved);
  }

  @override
  Future<void> save(PlaygroundSettings settings) =>
      text.write(encodePlaygroundSettings(settings));
}

/// A JSON file in the app's support directory on native builds; the browser's local storage on the web.
PlaygroundSettingsStore defaultPlaygroundSettingsStore() =>
    TextPlaygroundSettingsStore(appTextStore(playgroundSettingsName));

/// The one encoding every store writes, so no store can carry the key.
String encodePlaygroundSettings(PlaygroundSettings settings) =>
    jsonEncode(settings.toJson());

PlaygroundSettings decodePlaygroundSettings(String text) {
  final json = jsonDecode(text);
  if (json is! Map<String, Object?>) {
    throw FormatException('saved playground settings are not an object: $text');
  }
  return PlaygroundSettings.fromJson(json);
}
