import 'package:material_ui/material_ui.dart';

import 'package:omni_accelerant/l10n/app_localizations.dart';
import 'package:omni_accelerant/src/inference/inference_backend.dart';
import 'package:omni_accelerant/src/inference/text_engine.dart';

/// Where the browser detects, kept while the visitor moves between the photo and the live page (TP-W4.4).
final ValueNotifier<BrowserTextBackend> browserDetectorBackend = ValueNotifier(
  BrowserTextBackend.auto,
);

/// Makes the detector's backend for a choice; a worker runs one ORT build, so each choice gets its own.
typedef DetectorBackendFactory = InferenceBackend Function(
  BrowserTextBackend detector,
);

/// The browser detector's Auto, WebGPU and CPU, as the assistant offers them for its text model.
class DetectorBackendPicker extends StatelessWidget {
  const DetectorBackendPicker({
    super.key,
    required this.value,
    required this.onChanged,
  });

  final BrowserTextBackend value;

  /// Null while a step runs, which disables the picker.
  final ValueChanged<BrowserTextBackend>? onChanged;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final change = onChanged;
    return DropdownButtonFormField<BrowserTextBackend>(
      key: const Key('detector-backend'),
      isExpanded: true,
      initialValue: value,
      decoration: InputDecoration(labelText: l10n.aiBrowserBackend),
      items: <DropdownMenuItem<BrowserTextBackend>>[
        DropdownMenuItem(
          value: BrowserTextBackend.auto,
          child: Text(l10n.aiBrowserBackendAuto),
        ),
        DropdownMenuItem(
          value: BrowserTextBackend.webgpu,
          child: Text(l10n.aiBrowserBackendWebgpu),
        ),
        DropdownMenuItem(
          value: BrowserTextBackend.cpu,
          child: Text(l10n.aiBrowserBackendCpu),
        ),
      ],
      onChanged: change == null
          ? null
          : (choice) {
              if (choice != null && choice != value) change(choice);
            },
    );
  }
}
