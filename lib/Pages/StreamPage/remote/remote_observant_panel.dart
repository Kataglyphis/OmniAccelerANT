import 'package:anthology/Widgets/Scroll/details_tile.dart';
import 'package:anthology/Widgets/Status/status_widgets.dart';
import 'package:material_ui/material_ui.dart';
import 'package:url_launcher/link.dart';

import 'package:omni_accelerant/l10n/app_localizations.dart';
import 'package:omni_accelerant/Pages/StreamPage/remote/observant_address.dart';
import 'package:omni_accelerant/Pages/StreamPage/remote/remote_observant.dart';

/// The live camera page's card for an explicit ObservANT address; without one the page asks the ObservANT that serves it.
class RemoteObservantPanel extends StatelessWidget {
  const RemoteObservantPanel({super.key, required this.controller});

  final RemoteObservantController controller;

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = AppLocalizations.of(context)!;
    final TextTheme text = Theme.of(context).textTheme;
    return ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: 800),
      child: Card(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            spacing: 8,
            children: [
              Text(l10n.observantAddressTitle, style: text.titleMedium),
              Text(l10n.observantAddressHelp, style: text.bodySmall),
              RemoteObservantForm(
                controller: controller,
                withoutAddress: l10n.observantAddressOwn,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// The public site's closed line for whoever has an ObservANT at home: its address, then what [camera] shows of it.
class RemoteObservantTile extends StatelessWidget {
  const RemoteObservantTile({
    super.key,
    required this.controller,
    required this.camera,
  });

  final RemoteObservantController controller;

  /// Shown once the camera answers; before that there is nothing to ask.
  final List<Widget> camera;

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = AppLocalizations.of(context)!;
    return DetailsTile(
      title: l10n.observantHostedTitle,
      initiallyExpanded: controller.origin != null,
      childrenPadding: const EdgeInsets.all(16),
      children: [
        Text(l10n.observantHostedHelp),
        const SizedBox(height: 16),
        RemoteObservantForm(controller: controller),
        ListenableBuilder(
          listenable: controller,
          builder: (context, _) => controller.status is ObservantConnected
              ? Padding(
                  padding: const EdgeInsets.only(top: 24),
                  child: Column(spacing: 10, children: camera),
                )
              : const SizedBox.shrink(),
        ),
      ],
    );
  }
}

/// The field for an ObservANT address, with the connection's status and what blocks it.
class RemoteObservantForm extends StatefulWidget {
  const RemoteObservantForm({
    super.key,
    required this.controller,
    this.withoutAddress,
  });

  final RemoteObservantController controller;

  /// What the page does while the field is empty; null where it does nothing.
  final String? withoutAddress;

  @override
  State<RemoteObservantForm> createState() => _RemoteObservantFormState();
}

class _RemoteObservantFormState extends State<RemoteObservantForm> {
  late final TextEditingController _text = TextEditingController(
    text: widget.controller.origin?.toString() ?? '',
  );

  @override
  void initState() {
    super.initState();
    // A saved address is asked once per visit; the page's polls follow it without a click.
    if (widget.controller.origin != null &&
        widget.controller.status is ObservantOwnOrigin) {
      widget.controller.check();
    }
  }

  @override
  void dispose() {
    _text.dispose();
    super.dispose();
  }

  void _connect() => widget.controller.setAddress(_text.text);

  void _clear() {
    _text.clear();
    widget.controller.setAddress('');
  }

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = AppLocalizations.of(context)!;
    return ListenableBuilder(
      listenable: widget.controller,
      builder: (context, _) {
        final ObservantConnectionStatus status = widget.controller.status;
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          spacing: 8,
          children: [
            TextField(
              controller: _text,
              keyboardType: TextInputType.url,
              autocorrect: false,
              onSubmitted: (_) => _connect(),
              decoration: InputDecoration(
                labelText: l10n.observantAddressLabel,
                hintText: 'http://catcam.local:8080',
                errorText: switch (status) {
                  ObservantFailed(
                    error: InvalidObservantAddress(:final problem),
                  ) =>
                    _problemText(l10n, problem),
                  _ => null,
                },
              ),
            ),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                FilledButton(
                  onPressed: _connect,
                  child: Text(l10n.observantAddressConnect),
                ),
                if (widget.controller.origin != null) ...[
                  OutlinedButton(
                    onPressed: widget.controller.check,
                    child: Text(l10n.observantAddressCheckAgain),
                  ),
                  TextButton(
                    onPressed: _clear,
                    child: Text(l10n.observantAddressClear),
                  ),
                ],
              ],
            ),
            ..._statusLines(context, l10n, status),
          ],
        );
      },
    );
  }

  List<Widget> _statusLines(
    BuildContext context,
    AppLocalizations l10n,
    ObservantConnectionStatus status,
  ) {
    final String address = widget.controller.origin?.toString() ?? '';
    return switch (status) {
      ObservantOwnOrigin() => [
        if (widget.withoutAddress case final String line) Text(line),
      ],
      ObservantChecking(:final prompting) => [
        Row(
          spacing: 8,
          children: [
            const SizedBox.square(
              dimension: 16,
              child: CircularProgressIndicator(strokeWidth: 2),
            ),
            Expanded(
              child: Text(
                prompting
                    ? l10n.observantAddressPrompting(address)
                    : l10n.observantAddressChecking(address),
              ),
            ),
          ],
        ),
      ],
      ObservantConnected(:final name, :final version) => [
        StatusNotice(
          icon: Icons.check_circle_outline,
          tone: StatusTone.success,
          lines: [
            l10n.observantAddressConnected(name, version, address),
            l10n.observantAddressRemoteLimits,
          ],
        ),
        _ownPageLink(l10n),
      ],
      ObservantFailed(error: InvalidObservantAddress()) => const [],
      ObservantFailed(:final error) => [
        StatusNotice(
          icon: Icons.error_outline,
          tone: StatusTone.error,
          lines: _errorLines(l10n, error, address),
        ),
        if (error is MixedContentBlocked) _ownPageLink(l10n),
      ],
    };
  }

  List<String> _errorLines(
    AppLocalizations l10n,
    ObservantConnectionError error,
    String address,
  ) => switch (error) {
    InvalidObservantAddress(:final problem) => [_problemText(l10n, problem)],
    MixedContentBlocked() => [
      l10n.observantMixedContentTitle,
      l10n.observantMixedContentBody(address),
      '• ${l10n.observantMixedContentFixHttps}',
      '• ${l10n.observantMixedContentFixHttp(address)}',
    ],
    LocalNetworkRefused() => [l10n.observantLocalNetworkRefused(address)],
    ObservantUnreachable(:final localNetwork) => [
      l10n.observantAddressUnreachable(address, _pageOrigin()),
      if (localNetwork) l10n.observantUnreachableLocalNetwork,
    ],
    ObservantTimedOut() => [
      l10n.observantTimedOut(address, '${widget.controller.timeout.inSeconds}'),
    ],
    ObservantRefused(:final status, :final body) => [
      l10n.observantRefusedStatus(address, '$status', body),
    ],
    NotAnObservant() => [l10n.observantNotObservant(address)],
  };

  /// The page's origin, which ObservANT's `read_origins` must list before it answers this page.
  String _pageOrigin() {
    final Uri page = widget.controller.page;
    return page.hasAuthority ? page.origin : page.toString();
  }

  Widget _ownPageLink(AppLocalizations l10n) {
    final Uri? origin = widget.controller.origin;
    if (origin == null) return const SizedBox.shrink();
    return Link(
      uri: origin.resolve('/#/stream'),
      target: LinkTarget.blank,
      builder: (context, followLink) => TextButton.icon(
        onPressed: followLink,
        icon: const Icon(Icons.open_in_new),
        label: Text(l10n.observantAddressOpenOwn),
      ),
    );
  }
}

String _problemText(AppLocalizations l10n, ObservantAddressProblem problem) =>
    switch (problem) {
      ObservantAddressProblem.notUrl => l10n.observantAddressNotUrl,
      ObservantAddressProblem.scheme => l10n.observantAddressScheme,
      ObservantAddressProblem.noHost => l10n.observantAddressNoHost,
      ObservantAddressProblem.credentials => l10n.observantAddressCredentials,
      ObservantAddressProblem.path => l10n.observantAddressPath,
      ObservantAddressProblem.port => l10n.observantAddressPort,
    };
