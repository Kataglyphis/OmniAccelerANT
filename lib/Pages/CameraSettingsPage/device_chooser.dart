import 'package:material_ui/material_ui.dart';
import 'package:omni_accelerant/l10n/app_localizations.dart';
import 'package:omni_accelerant/src/inference/execution_providers.dart';
import 'package:omni_accelerant/utils/json_utils.dart';

/// A device ObservANT's `GET /devices` lists: what its model can run on.
@immutable
class ObservantDevice {
  const ObservantDevice({
    required this.name,
    this.kind = '',
    this.adapter,
    this.loads = false,
    this.reason,
  });

  /// The list in [body]; `null` for anything but ObservANT's answer.
  static List<ObservantDevice>? parseList(String? body) {
    final devices = decodeJsonObject(body)?['devices'];
    if (devices is! List) return null;
    return <ObservantDevice>[
      for (final device in devices)
        if (device case {'name': final String name, 'loads': final bool loads})
          ObservantDevice(
            name: name,
            kind: switch (device['kind']) {
              final String kind => kind,
              _ => '',
            },
            adapter: switch (device['adapter']) {
              final String adapter => adapter,
              _ => null,
            },
            loads: loads,
            reason: switch (device['reason']) {
              final String reason => reason,
              _ => null,
            },
          ),
    ];
  }

  final String name;

  /// `cpu`, `gpu` or `npu`.
  final String kind;

  /// The graphics card's own name.
  final String? adapter;
  final bool loads;

  /// Why it does not load, in ObservANT's words.
  final String? reason;

  String get label => deviceLabel(name, kind: kind, adapter: adapter);
}

/// What ObservANT's model runs on. The list is read on request: its first answer takes seconds where a GPU driver loads.
class DeviceChooser extends StatefulWidget {
  const DeviceChooser({
    super.key,
    required this.device,
    required this.fetchDevices,
    required this.onChosen,
    this.switching = false,
    this.error,
  });

  /// The chosen device, [autoDevice] among them.
  final String device;

  /// The chosen one is still loading.
  final bool switching;

  /// Why the chosen one does not run; the model then runs on another.
  final String? error;

  /// `GET /devices`, or `null`.
  final Future<String?> Function() fetchDevices;
  final void Function(String device) onChosen;

  @override
  State<DeviceChooser> createState() => _DeviceChooserState();
}

class _DeviceChooserState extends State<DeviceChooser> {
  List<ObservantDevice>? _devices;
  bool _asking = false;
  bool _failed = false;

  Future<void> _find() async {
    setState(() {
      _asking = true;
      _failed = false;
    });
    String? body;
    try {
      body = await widget.fetchDevices();
    } on Object {
      body = null;
    }
    if (!mounted) return;
    setState(() {
      _asking = false;
      _devices = ObservantDevice.parseList(body);
      _failed = _devices == null;
    });
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final theme = Theme.of(context);
    final devices = _devices ?? const <ObservantDevice>[];
    final labels = <String, String>{
      autoDevice: l10n.cameraDeviceAutomatic,
      for (final d in devices)
        if (d.loads) d.name: d.label,
    };
    // The chosen one stays in the list whether or not it loads: the menu shows what the camera was told.
    labels.putIfAbsent(
      widget.device,
      () => devices
          .where((d) => d.name == widget.device)
          .map((d) => d.label)
          .firstWhere(
            (_) => true,
            orElse: () => executionProviderLabel(widget.device),
          ),
    );
    final refused = devices.where((d) => !d.loads);
    return ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: 560),
      child: Column(
        spacing: 4,
        children: [
          Row(
            mainAxisSize: MainAxisSize.min,
            spacing: 8,
            children: [
              Flexible(
                child: DropdownButton<String>(
                  key: const ValueKey('camera-device'),
                  isExpanded: true,
                  value: widget.device,
                  items: [
                    for (final MapEntry(:key, :value) in labels.entries)
                      DropdownMenuItem<String>(
                        value: key,
                        child: Text(value, overflow: TextOverflow.ellipsis),
                      ),
                  ],
                  onChanged: widget.switching
                      ? null
                      : (device) {
                          if (device != null) widget.onChosen(device);
                        },
                ),
              ),
              if (_asking || widget.switching)
                const SizedBox.square(
                  dimension: 18,
                  child: CircularProgressIndicator(strokeWidth: 2),
                )
              else if (_devices == null)
                IconButton(
                  key: const ValueKey('camera-find-devices'),
                  tooltip: l10n.cameraDeviceFind,
                  icon: const Icon(Icons.manage_search),
                  onPressed: _find,
                ),
            ],
          ),
          if (widget.switching) Text(l10n.cameraDeviceSwitching),
          if (widget.error case final error?)
            Text(
              l10n.cameraDeviceFailed(error),
              textAlign: TextAlign.center,
              style: TextStyle(color: theme.colorScheme.error),
            ),
          if (_failed) Text(l10n.cameraDevicesUnknown),
          for (final d in refused)
            Text(
              l10n.cameraDeviceRefused(d.label, d.reason ?? ''),
              style: theme.textTheme.bodySmall,
              textAlign: TextAlign.center,
            ),
          Text(
            l10n.cameraRunsOnHelp,
            style: theme.textTheme.bodySmall,
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }
}
