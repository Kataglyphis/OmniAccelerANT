import 'package:material_ui/material_ui.dart';
import 'package:omni_accelerant/src/rust/api/onnx.dart' as onnx;
import 'package:omni_accelerant/src/rust/api/text.dart' as text;

/// The device a webcam session takes unless the viewer names one: the core times what loads here and picks the fastest.
const String autoDevice = 'auto';

/// How a device or GenAI provider is written for people; `cuda:1` is `CUDA 1`, and an unknown name shows as the core wrote it.
String executionProviderLabel(String name) {
  final int colon = name.indexOf(':');
  if (colon > 0) {
    final String provider = executionProviderLabel(name.substring(0, colon));
    return '$provider ${name.substring(colon + 1)}';
  }
  return switch (name) {
    'cpu' => 'CPU',
    'cuda' => 'CUDA',
    'directml' || 'dml' => 'DirectML',
    'migraphx' => 'MIGraphX',
    'xnnpack' => 'XNNPACK',
    'dnnl' => 'oneDNN',
    'qnn' => 'QNN',
    'spacemit' => 'SpacemiT',
    _ => name,
  };
}

/// A device as a list shows it: what it is, its card where the driver names one, and the provider that runs it.
/// `GPU · NVIDIA GeForce RTX 2080 (DirectML)`; a [kind] that is the whole name, as the plain CPU, stands alone.
String deviceLabel(String name, {String kind = '', String? adapter}) {
  final String provider = executionProviderLabel(name);
  final String what = kind.toUpperCase();
  final String card = adapter?.trim() ?? '';
  if (what.isEmpty || what == provider) return provider;
  return card.isEmpty ? '$what ($provider)' : '$what · $card ($provider)';
}

/// The bridge's probe of what this package loads on this host, run once on request: with a GPU stack it takes seconds.
class ExecutionProviders extends ChangeNotifier {
  ExecutionProviders({
    Future<List<onnx.InferenceDevice>> Function()? devices,
    Future<List<String>> Function()? textProviders,
  }) : _probeDevices = devices ?? onnx.inferenceDevices,
       _probeText = textProviders ?? text.textProviders;

  static final ExecutionProviders instance = ExecutionProviders();

  final Future<List<onnx.InferenceDevice>> Function() _probeDevices;
  final Future<List<String>> Function() _probeText;

  List<onnx.InferenceDevice>? _devices;
  List<String>? _text;
  Future<void>? _probe;

  /// Why the last probe failed; a later [probe] tries again.
  Object? error;

  bool get probed => _devices != null;

  bool get probing => _probe != null && !probed;

  /// [autoDevice], then each detector device that loads; `null` until [probe].
  List<String>? get detectorDevices => switch (_devices) {
    final List<onnx.InferenceDevice> devices => <String>[
      autoDevice,
      for (final d in devices)
        if (d.loads) d.name,
    ],
    null => null,
  };

  /// The devices this package registers that do not load here, with the core's reason.
  List<onnx.InferenceDevice> get refused => <onnx.InferenceDevice>[
    for (final d in _devices ?? const <onnx.InferenceDevice>[])
      if (!d.loads) d,
  ];

  /// [name] as a list shows it, with its card once the probe knows it.
  String label(String name) {
    for (final d in _devices ?? const <onnx.InferenceDevice>[]) {
      if (d.name == name) {
        return deviceLabel(name, kind: d.kind, adapter: d.adapter);
      }
    }
    return executionProviderLabel(name);
  }

  /// GenAI's names for the devices that load; `null` until [probe].
  List<String>? get textProviders => _text;

  Future<void> probe() {
    final Future<void>? running = _probe;
    if (running != null) return running;
    final Future<void> started = _probe = _run();
    notifyListeners();
    return started;
  }

  Future<void> _run() async {
    try {
      final devices = await _probeDevices();
      _text = await _probeText();
      _devices = devices;
      error = null;
    } on Object catch (e) {
      error = e;
      _probe = null;
    }
    notifyListeners();
  }
}

/// A dropdown of the providers [offered] lists, or of [value] alone until the probe ran; a value that cannot load is replaced.
class ExecutionProviderPicker extends StatefulWidget {
  const ExecutionProviderPicker({
    super.key,
    required this.providers,
    required this.offered,
    required this.value,
    required this.onChanged,
    required this.label,
    required this.probeTooltip,
    this.autoLabel = 'Automatic',
    this.probeOnShow = false,
    this.enabled = true,
  });

  final ExecutionProviders providers;

  /// What the probe offers, [ExecutionProviders.detectorDevices] or [ExecutionProviders.textProviders].
  final List<String>? Function(ExecutionProviders providers) offered;
  final String value;
  final ValueChanged<String> onChanged;
  final String label;
  final String probeTooltip;
  final String autoLabel;

  /// Probes when shown; the live camera page waits for a click, as the probe would delay its first frame.
  final bool probeOnShow;
  final bool enabled;

  @override
  State<ExecutionProviderPicker> createState() =>
      _ExecutionProviderPickerState();
}

class _ExecutionProviderPickerState extends State<ExecutionProviderPicker> {
  @override
  void initState() {
    super.initState();
    // Before listening: its start notifies, and a rebuild is not allowed here.
    if (widget.probeOnShow) widget.providers.probe();
    widget.providers.addListener(_probed);
    _replaceUnloadable();
  }

  @override
  void dispose() {
    widget.providers.removeListener(_probed);
    super.dispose();
  }

  void _probed() {
    _replaceUnloadable();
    if (mounted) setState(() {});
  }

  void _replaceUnloadable() {
    final List<String>? offered = widget.offered(widget.providers);
    if (offered != null &&
        offered.isNotEmpty &&
        !offered.contains(widget.value)) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) widget.onChanged(offered.first);
      });
    }
  }

  // An empty name is the core's default device, as `auto` is: both read as the automatic choice.
  String _name(String value) => value == autoDevice || value.isEmpty
      ? widget.autoLabel
      : widget.providers.label(value);

  @override
  Widget build(BuildContext context) {
    final ExecutionProviders providers = widget.providers;
    final List<String> offered = switch (widget.offered(providers)) {
      final List<String> names when names.isNotEmpty => names,
      _ => <String>[widget.value],
    };
    final List<onnx.InferenceDevice> refused = providers.refused;
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Text('${widget.label}: '),
        DropdownButton<String>(
          key: const ValueKey<String>('epPicker'),
          value: offered.contains(widget.value) ? widget.value : offered.first,
          items: <DropdownMenuItem<String>>[
            for (final String name in offered)
              DropdownMenuItem<String>(value: name, child: Text(_name(name))),
          ],
          onChanged: widget.enabled
              ? (String? name) {
                  if (name != null) widget.onChanged(name);
                }
              : null,
        ),
        if (!providers.probed)
          IconButton(
            key: const ValueKey<String>('epProbe'),
            tooltip: widget.probeTooltip,
            icon: providers.probing
                ? const SizedBox.square(
                    dimension: 18,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : const Icon(Icons.manage_search),
            onPressed: providers.probing ? null : providers.probe,
          )
        else if (refused.isNotEmpty)
          Tooltip(
            message: <String>[
              for (final d in refused)
                '${providers.label(d.name)}: ${d.reason ?? ''}',
            ].join('\n'),
            child: const Padding(
              padding: EdgeInsets.all(8),
              child: Icon(Icons.info_outline, size: 18),
            ),
          ),
      ],
    );
  }
}

/// The engine that runs the model now, such as `ort on directml`, as a chip; [words] say it plainly instead.
class ExecutionProviderChip extends StatelessWidget {
  const ExecutionProviderChip({
    super.key,
    required this.engine,
    this.words,
    this.textKey = const ValueKey<String>('inferenceProvider'),
  });

  final String engine;

  /// With them the engine is the tooltip.
  final String? words;

  /// Integration tests read the text by this key.
  final Key textKey;

  @override
  Widget build(BuildContext context) {
    final Widget chip = Chip(
      avatar: const Icon(Icons.memory, size: 18),
      label: Text(words ?? engine, key: textKey),
      visualDensity: VisualDensity.compact,
    );
    return words == null ? chip : Tooltip(message: engine, child: chip);
  }
}
