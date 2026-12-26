import 'package:anthology/Widgets/Status/status_widgets.dart';
import 'package:intl/intl.dart' show NumberFormat;
import 'package:material_ui/material_ui.dart';

import 'package:omni_accelerant/l10n/app_localizations.dart';
import 'package:omni_accelerant/src/inference/execution_providers.dart';

/// Where a camera's session is: the line under its picture says so in its colour.
enum CameraRunState { preparing, running, stalled, stopped }

/// The one stats and provenance line under every camera: the rate, the time per frame, what is in view and the
/// engine that ran it, for the native webcam, the browser's camera and ObservANT alike.
class DetectionStats extends StatelessWidget {
  const DetectionStats({
    super.key,
    this.count,
    this.state = CameraRunState.running,
    this.fps,
    this.ms,
    this.engine,
    this.engineKey = const ValueKey<String>('inferenceProvider'),
    this.stalledFor = Duration.zero,
  });

  final CameraRunState state;

  /// Frames per second and milliseconds per frame; `null` from a source that does not measure them.
  final double? fps;
  final double? ms;

  /// Boxes in view now; `null` from a source that does not count them, which then shows only its engine.
  final int? count;

  /// The engine that ran the model, `ort on cpu · detector.onnx`, kept after a stop; `null` hides the chip.
  final String? engine;

  /// Integration tests read the chip's text by this key; ObservANT's chip has its own.
  final Key engineKey;

  /// How long a [CameraRunState.stalled] session has gone without a frame.
  final Duration stalledFor;

  String? _line(AppLocalizations l10n) {
    final fps = this.fps;
    final ms = this.ms;
    final count = this.count;
    return switch (state) {
      CameraRunState.stopped => l10n.cameraStopped,
      CameraRunState.preparing => l10n.cameraPreparingModel,
      CameraRunState.stalled => l10n.noFramesFor(stalledFor.inSeconds),
      CameraRunState.running when fps != null && ms != null =>
        l10n.cameraDetectionRate(
          NumberFormat('0.0', l10n.localeName).format(fps),
          ms.round(),
          count ?? 0,
        ),
      CameraRunState.running when count != null => l10n.detectionFound(count),
      CameraRunState.running => null,
    };
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final engine = this.engine;
    final line = _line(l10n);
    return Wrap(
      spacing: 8,
      runSpacing: 4,
      alignment: WrapAlignment.center,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: <Widget>[
        if (line != null)
          Text(
            line,
            key: const Key('camera-rate'),
            style: TextStyle(
              fontWeight: FontWeight.bold,
              color: statusColors(context, switch (state) {
                CameraRunState.running => StatusTone.success,
                CameraRunState.preparing => StatusTone.neutral,
                _ => StatusTone.error,
              }).foreground,
            ),
          ),
        if (engine != null)
          ExecutionProviderChip(engine: engine, textKey: engineKey),
      ],
    );
  }
}
