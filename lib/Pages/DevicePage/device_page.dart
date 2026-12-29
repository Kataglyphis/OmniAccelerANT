import 'package:anthology/Layout/ResponsiveDesign/single_page.dart';
import 'package:anthology/Pages/Footer/footer.dart';
import 'package:anthology/Widgets/Device/board_panel.dart';
import 'package:anthology/app_attributes.dart';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:material_ui/material_ui.dart';
import 'package:omni_accelerant/Pages/DevicePage/esp32_controller.dart';
import 'package:omni_accelerant/l10n/app_localizations.dart';

/// The ESP32-S3 board: port, telemetry, the status LED and a manual ping. All protocol work lives in Rust; this page is a
/// view over [Esp32Controller].
class DevicePage extends StatefulWidget {
  const DevicePage({
    super.key,
    required this.appAttributes,
    required this.footer,
    this.controller,
    this.webSerial = kIsWeb,
  });

  final AppAttributes appAttributes;
  final Footer footer;

  /// Injected by widget tests; production owns its controller.
  final Esp32Controller? controller;

  /// The web build, where the board is reached through Web Serial or refused.
  final bool webSerial;

  @override
  State<DevicePage> createState() => _DevicePageState();
}

class _DevicePageState extends State<DevicePage> {
  late final Esp32Controller _controller;
  late final bool _ownsController;

  @override
  void initState() {
    super.initState();
    _ownsController = widget.controller == null;
    _controller = widget.controller ?? Esp32Controller();
    _controller.refresh();
  }

  @override
  void dispose() {
    if (_ownsController) _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return SinglePage(
      footer: widget.footer,
      appAttributes: widget.appAttributes,
      showMediumSizeLayout: widget.appAttributes.showMediumSizeLayout,
      showLargeSizeLayout: widget.appAttributes.showLargeSizeLayout,
      children: <Widget>[
        Padding(
          padding: const EdgeInsets.all(16),
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 820),
              child: AnimatedBuilder(
                animation: _controller,
                builder: (BuildContext context, Widget? child) =>
                    _panel(AppLocalizations.of(context)!),
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _panel(AppLocalizations l10n) => BoardPanel(
    board: _controller.board,
    unavailable: _controller.available
        ? null
        : widget.webSerial
        ? l10n.deviceWebSerialMissing
        : l10n.deviceDesktopOnly,
    // The browser's detections do not reach the board yet.
    flashes: !widget.webSerial,
    onChoose: _controller.select,
    onRescan: _controller.refresh,
    onConnect: _controller.connect,
    onDisconnect: _controller.disconnect,
    onPing: _controller.ping,
    onLed: (int red, int green, int blue, int blinkMs) =>
        _controller.setLed(red, green, blue, blinkMs: blinkMs),
    onAdd: _controller.canRequestPort ? _controller.addPort : null,
  );
}
