import 'package:anthology/Widgets/Detection/class_names.dart';
import 'package:omni_accelerant/src/rust/api/onnx.dart';

List<String>? _names;

/// The detector's class names at their class ids, from OxidANT; empty where the Rust core did not load.
List<String> detectorClassNames() {
  final known = _names;
  if (known != null) {
    return known;
  }
  try {
    return _names = detectorLabels();
  } catch (_) {
    return const <String>[];
  }
}

/// The watched [classes] as one label, `Katze / Hund`, its first letter upper case.
String watchedLabel(List<String> classes, String languageCode) {
  final label = classes.map((c) => className(c, languageCode)).join(' / ');
  return label.isEmpty ? label : label[0].toUpperCase() + label.substring(1);
}
