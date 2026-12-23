import 'package:anthology/Layout/ResponsiveDesign/single_page.dart';
import 'package:anthology/Pages/Footer/footer.dart';
import 'package:anthology/Widgets/Status/status_widgets.dart';
import 'package:anthology/app_attributes.dart';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:material_ui/material_ui.dart';
import 'package:omni_accelerant/Pages/DevicePage/esp32_controller.dart';
import 'package:omni_accelerant/l10n/app_localizations.dart';
import 'package:omni_accelerant/src/rust/api/esp32.dart';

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
                builder: (BuildContext context, Widget? child) => _DevicePanel(
                  controller: _controller,
                  webSerial: widget.webSerial,
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class _DevicePanel extends StatefulWidget {
  const _DevicePanel({required this.controller, required this.webSerial});

  final Esp32Controller controller;
  final bool webSerial;

  @override
  State<_DevicePanel> createState() => _DevicePanelState();
}

class _DevicePanelState extends State<_DevicePanel> {
  double _red = 0;
  double _green = 0;
  double _blue = 255;

  @override
  Widget build(BuildContext context) {
    final Esp32Controller controller = widget.controller;
    final AppLocalizations l10n = AppLocalizations.of(context)!;
    final ThemeData theme = Theme.of(context);

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Wrap(
              spacing: 16,
              runSpacing: 8,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: <Widget>[
                Text(l10n.deviceTitle, style: theme.textTheme.headlineSmall),
                _StatusChip(controller: controller),
              ],
            ),
            const SizedBox(height: 8),
            // The browser's detections do not reach the board yet.
            Text(
              widget.webSerial
                  ? l10n.deviceIntro
                  : '${l10n.deviceIntro} ${l10n.deviceIntroCamera}',
              style: theme.textTheme.bodyMedium,
            ),
            const SizedBox(height: 24),
            if (!controller.available)
              StatusNotice(
                key: const Key('device-unavailable'),
                tone: StatusTone.neutral,
                icon: widget.webSerial
                    ? Icons.usb_off
                    : Icons.desktop_windows_outlined,
                lines: <String>[
                  widget.webSerial
                      ? l10n.deviceWebSerialMissing
                      : l10n.deviceDesktopOnly,
                ],
              )
            else ...<Widget>[
              _connection(controller, l10n),
              if (controller.error case final String error) ...<Widget>[
                const SizedBox(height: 12),
                StatusNotice.error(
                  l10n.deviceFailed,
                  icon: Icons.error_outline,
                  detail: error,
                ),
              ],
              if (controller.connected) ...<Widget>[
                const Divider(height: 48),
                _telemetry(theme, controller),
                const SizedBox(height: 24),
                _ledControls(controller),
              ],
            ],
          ],
        ),
      ),
    );
  }

  /// The port and what can be done with it. A browser lists no port before its chooser granted one, so there adding the
  /// board is the first step and the only one shown.
  Widget _connection(Esp32Controller controller, AppLocalizations l10n) {
    final List<Esp32Device> devices = controller.devices;
    final VoidCallback? add = controller.loading ? null : controller.addPort;
    const Key addKey = Key('device-web-serial-add');
    const Icon addIcon = Icon(Icons.add_link);
    final bool first = devices.isEmpty && controller.canRequestPort;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      spacing: 12,
      children: <Widget>[
        if (first)
          FilledButton.icon(
            key: addKey,
            onPressed: add,
            icon: addIcon,
            label: Text(l10n.deviceWebSerialAdd),
          )
        else
          Row(
            children: <Widget>[
              Expanded(child: _portPicker(controller, l10n)),
              const SizedBox(width: 8),
              IconButton(
                tooltip: l10n.devicePortRescan,
                onPressed: controller.loading ? null : controller.refresh,
                icon: const Icon(Icons.refresh),
              ),
            ],
          ),
        Text(
          first
              ? l10n.deviceWebSerialHint
              : devices.isEmpty
              ? l10n.devicePortHint
              : l10n.devicePortCount(
                  devices.where((Esp32Device d) => d.espressif).length,
                  devices.length,
                ),
          style: Theme.of(context).textTheme.bodySmall,
        ),
        if (!first)
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: <Widget>[
              FilledButton.icon(
                onPressed: controller.loading || controller.selectedPath == null
                    ? null
                    : controller.connected
                    ? controller.disconnect
                    : controller.connect,
                icon: Icon(controller.connected ? Icons.link_off : Icons.link),
                label: Text(
                  controller.connected
                      ? l10n.deviceDisconnect
                      : l10n.deviceConnect,
                ),
              ),
              if (controller.canRequestPort)
                OutlinedButton.icon(
                  key: addKey,
                  onPressed: add,
                  icon: addIcon,
                  label: Text(l10n.deviceWebSerialAdd),
                ),
            ],
          ),
      ],
    );
  }

  Widget _portPicker(Esp32Controller controller, AppLocalizations l10n) =>
      InputDecorator(
        decoration: InputDecoration(labelText: l10n.devicePort),
        child: DropdownButtonHideUnderline(
          child: DropdownButton<String>(
            value: controller.selectedPath,
            isExpanded: true,
            isDense: true,
            hint: Text(
              controller.devices.isEmpty
                  ? l10n.devicePortNone
                  : l10n.devicePortSelect,
            ),
            items: <DropdownMenuItem<String>>[
              for (final Esp32Device device in controller.devices)
                DropdownMenuItem<String>(
                  value: device.path,
                  child: Text(
                    _portLabel(device, l10n),
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
            ],
            onChanged: controller.loading ? null : controller.select,
          ),
        ),
      );

  Widget _telemetry(ThemeData theme, Esp32Controller controller) {
    final AppLocalizations l10n = AppLocalizations.of(context)!;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Text(l10n.boardHeading, style: theme.textTheme.titleMedium),
        const SizedBox(height: 12),
        Wrap(
          spacing: 28,
          runSpacing: 12,
          children: <Widget>[
            _Info(label: 'Firmware', value: controller.firmware ?? '—'),
            _Info(label: 'MAC', value: controller.mac ?? '—'),
            _Info(
              label: l10n.deviceUptime,
              value: _formatUptime(controller.uptimeMs),
            ),
            _Info(
              label: l10n.deviceFreeHeap,
              value: _formatHeap(controller.freeHeap),
            ),
            _Info(
              label: l10n.deviceTemperature,
              value: _formatTemperature(controller.temperatureCentiC),
            ),
            _Info(
              label: l10n.deviceBootButton,
              value: controller.buttonDown
                  ? l10n.deviceButtonDown
                  : l10n.deviceButtonUp,
            ),
            _Info(
              label: l10n.deviceDetections,
              value: '${controller.detectionCount}',
            ),
            if (controller.cameraSeen)
              _Info(
                label: l10n.deviceCamera,
                value: controller.cameraDetections == 0
                    ? l10n.deviceCameraNothing
                    : l10n.deviceCameraHits(
                        controller.cameraDetections,
                        (controller.cameraScorePermille / 10).round(),
                      ),
              ),
          ],
        ),
        const SizedBox(height: 12),
        OutlinedButton.icon(
          onPressed: controller.ping,
          icon: const Icon(Icons.network_ping),
          label: Text(
            controller.lastPong == 0
                ? 'Ping'
                : l10n.devicePing('${controller.lastPong}'),
          ),
        ),
      ],
    );
  }

  Widget _ledControls(Esp32Controller controller) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Row(
          children: <Widget>[
            Text(
              AppLocalizations.of(context)!.statusLedLabel,
              style: Theme.of(context).textTheme.titleMedium,
            ),
            const SizedBox(width: 12),
            Container(
              width: 28,
              height: 28,
              decoration: BoxDecoration(
                color: Color.fromARGB(
                  255,
                  _red.round(),
                  _green.round(),
                  _blue.round(),
                ),
                border: Border.all(color: Theme.of(context).dividerColor),
                borderRadius: BorderRadius.circular(6),
              ),
            ),
          ],
        ),
        const SizedBox(height: 4),
        Text(
          AppLocalizations.of(context)!.deviceLedNote,
          style: Theme.of(context).textTheme.bodySmall,
        ),
        const SizedBox(height: 8),
        _LedSlider(
          label: 'R',
          value: _red,
          color: Colors.red,
          onChanged: (double value) => setState(() => _red = value),
        ),
        _LedSlider(
          label: 'G',
          value: _green,
          color: Colors.green,
          onChanged: (double value) => setState(() => _green = value),
        ),
        _LedSlider(
          label: 'B',
          value: _blue,
          color: Colors.blue,
          onChanged: (double value) => setState(() => _blue = value),
        ),
        const SizedBox(height: 8),
        Wrap(
          spacing: 8,
          children: <Widget>[
            FilledButton(
              onPressed: () => controller.setLed(
                _red.round(),
                _green.round(),
                _blue.round(),
              ),
              child: Text(AppLocalizations.of(context)!.applyButton),
            ),
            OutlinedButton(
              onPressed: () => controller.setLed(
                _red.round(),
                _green.round(),
                _blue.round(),
                blinkMs: 500,
              ),
              child: Text(AppLocalizations.of(context)!.pulseButton),
            ),
            TextButton(
              onPressed: () => controller.setLed(0, 0, 0),
              child: Text(AppLocalizations.of(context)!.offButton),
            ),
          ],
        ),
      ],
    );
  }

  String _portLabel(Esp32Device device, AppLocalizations l10n) {
    final String product =
        device.product ?? device.manufacturer ?? l10n.devicePort;
    final String mac = device.serialNumber ?? '';
    final String vendor = device.espressif ? 'ESP32 · ' : '';
    return '$vendor${device.path} · $product${mac.isEmpty ? '' : ' · $mac'}';
  }
}

class _Info extends StatelessWidget {
  const _Info({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Text(label, style: Theme.of(context).textTheme.labelSmall),
        Text(value, style: Theme.of(context).textTheme.bodyLarge),
      ],
    );
  }
}

class _LedSlider extends StatelessWidget {
  const _LedSlider({
    required this.label,
    required this.value,
    required this.color,
    required this.onChanged,
  });

  final String label;
  final double value;
  final Color color;
  final ValueChanged<double> onChanged;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: <Widget>[
        SizedBox(
          width: 20,
          child: Text(label, style: TextStyle(color: color)),
        ),
        Expanded(
          child: Slider(
            value: value,
            max: 255,
            divisions: 255,
            label: '${value.round()}',
            activeColor: color,
            onChanged: onChanged,
          ),
        ),
        SizedBox(
          width: 36,
          child: Text('${value.round()}', textAlign: TextAlign.end),
        ),
      ],
    );
  }
}

class _StatusChip extends StatelessWidget {
  const _StatusChip({required this.controller});

  final Esp32Controller controller;

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = AppLocalizations.of(context)!;
    final (StatusTone tone, String label) = switch (controller) {
      Esp32Controller(connected: true) => (
        StatusTone.success,
        l10n.deviceConnected,
      ),
      Esp32Controller(loading: true) => (
        StatusTone.neutral,
        l10n.deviceConnecting,
      ),
      Esp32Controller(error: null) => (
        StatusTone.neutral,
        l10n.deviceDisconnected,
      ),
      _ => (StatusTone.error, l10n.deviceError),
    };
    return Chip(
      avatar: Icon(
        Icons.circle,
        size: 12,
        color: statusColors(context, tone).foreground,
      ),
      label: Text(label),
      visualDensity: VisualDensity.compact,
    );
  }
}

String _formatUptime(int? milliseconds) {
  if (milliseconds == null) return '—';
  final int seconds = milliseconds ~/ 1000;
  if (seconds < 60) return '${seconds}s';
  final int minutes = seconds ~/ 60;
  if (minutes < 60) return '${minutes}m ${seconds % 60}s';
  return '${minutes ~/ 60}h ${minutes % 60}m';
}

String _formatHeap(int? bytes) {
  if (bytes == null || bytes == 0) return '—';
  return '${(bytes / 1024).toStringAsFixed(1)} KiB';
}

String _formatTemperature(int? centiCelsius) {
  if (centiCelsius == null || centiCelsius == 0) return '—';
  return '${(centiCelsius / 100).toStringAsFixed(1)} °C';
}
