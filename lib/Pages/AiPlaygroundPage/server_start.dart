import 'package:anthology/Widgets/stage_start.dart';
import 'package:material_ui/material_ui.dart';
import 'package:omni_accelerant/Pages/AiPlaygroundPage/playground_settings.dart';
import 'package:omni_accelerant/l10n/app_localizations.dart';

/// The start where no model runs on this device: which server and which of its models should answer.
class ServerStart extends StatefulWidget {
  const ServerStart({
    super.key,
    required this.ask,
    required this.onUse,
    this.address = '',
    this.model = '',
  });

  /// What to enter here.
  final String ask;

  /// Takes the checked address and the model's name.
  final void Function(String address, String model) onUse;

  /// What the settings hold already.
  final String address;
  final String model;

  @override
  State<ServerStart> createState() => _ServerStartState();
}

class _ServerStartState extends State<ServerStart> {
  late final TextEditingController _address = TextEditingController(
    text: widget.address,
  );
  late final TextEditingController _model = TextEditingController(
    text: widget.model,
  );
  bool _refused = false;

  @override
  void dispose() {
    _address.dispose();
    _model.dispose();
    super.dispose();
  }

  void _use() {
    final String? address = serverAddressOf(_address.text);
    setState(() => _refused = address == null);
    if (address != null) widget.onUse(address, _model.text.trim());
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    return StageStart(
      lines: <String>[widget.ask],
      children: <Widget>[
        TextField(
          key: const ValueKey<String>('serverAddress'),
          controller: _address,
          keyboardType: TextInputType.url,
          autocorrect: false,
          decoration: InputDecoration(
            labelText: l10n.aiServerAddress,
            errorText: _refused ? l10n.aiServerInvalid : null,
            errorMaxLines: 3,
            border: const OutlineInputBorder(),
          ),
        ),
        TextField(
          key: const ValueKey<String>('serverModel'),
          controller: _model,
          autocorrect: false,
          decoration: InputDecoration(
            labelText: l10n.aiServerModel,
            border: const OutlineInputBorder(),
          ),
        ),
        ListenableBuilder(
          listenable: Listenable.merge(<Listenable>[_address, _model]),
          builder: (context, _) => FilledButton(
            onPressed:
                _address.text.trim().isEmpty || _model.text.trim().isEmpty
                ? null
                : _use,
            child: Text(l10n.aiServerUse),
          ),
        ),
      ],
    );
  }
}
