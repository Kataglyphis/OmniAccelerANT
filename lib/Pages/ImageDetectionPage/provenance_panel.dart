import 'package:anthology/Widgets/Status/status_widgets.dart';
import 'package:material_ui/material_ui.dart';

import 'package:omni_accelerant/l10n/app_localizations.dart';
import 'package:omni_accelerant/src/inference/inference_backend.dart';

/// The text for why the loader chose its build.
String inferenceReasonText(AppLocalizations l10n, InferenceProvenance p) =>
    switch (p.reason) {
      InferenceReason.jspiWebgpu => l10n.inferenceReasonJspiWebgpu,
      InferenceReason.noJspi => l10n.inferenceReasonNoJspi,
      InferenceReason.noSecureContext => l10n.inferenceReasonNoSecureContext,
      InferenceReason.noWebgpu => l10n.inferenceReasonNoWebgpu,
      InferenceReason.noAdapter => l10n.inferenceReasonNoAdapter,
      InferenceReason.adapterError => l10n.inferenceReasonAdapterError,
      InferenceReason.adapterTimeout => l10n.inferenceReasonAdapterTimeout,
      InferenceReason.requested => l10n.inferenceReasonRequested,
      InferenceReason.unknown => l10n.inferenceReasonUnknown(p.reasonCode),
    };

/// The text for a refusal of the worker or the loader, by its code.
String inferenceErrorText(AppLocalizations l10n, InferenceProbe probe) =>
    switch (probe.errorCode) {
      'unverifiable' => l10n.inferenceErrorUnverifiable,
      'hash-mismatch' => l10n.inferenceErrorHashMismatch,
      'fetch-failed' => l10n.inferenceErrorFetch,
      'build-not-staged' ||
      'no-bundle' ||
      'bad-manifest' => l10n.inferenceErrorNotStaged,
      'worker-failed' => l10n.inferenceErrorWorker,
      'model-missing' => l10n.inferenceErrorModelMissing,
      'model-hash-mismatch' => l10n.inferenceErrorModelHash,
      'timeout' => l10n.inferenceErrorTimeout,
      notWebCode => l10n.inferenceErrorNotWeb,
      _ => l10n.inferenceErrorOther(
        probe.errorCode ?? '',
        probe.errorMessage ?? '',
      ),
    };

/// Which ORT build runs in this browser, on what, and why; on a refusal, why local inference is unavailable.
class ProvenancePanel extends StatelessWidget {
  const ProvenancePanel({super.key, required this.probe});

  final InferenceProbe probe;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final p = probe.provenance;
    final theme = Theme.of(context);
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              l10n.inferenceProvenanceTitle,
              style: theme.textTheme.titleMedium,
            ),
            const SizedBox(height: 8),
            if (!probe.ok)
              Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: StatusNotice.error(
                  l10n.inferenceUnavailable(inferenceErrorText(l10n, probe)),
                  key: const Key('inference-refusal'),
                ),
              ),
            if (p != null) _rows(l10n, p),
          ],
        ),
      ),
    );
  }

  Widget _rows(AppLocalizations l10n, InferenceProvenance p) {
    final caps = p.capabilities;
    final adapter = caps.adapter;
    String yesNo(bool value) => value ? l10n.inferenceYes : l10n.inferenceNo;
    final rows = <(String, String, String)>[
      ('build', l10n.inferenceBuild, '${p.build} · ${p.buildHash}'),
      if (p.model case final model?)
        (
          'model',
          l10n.inferenceModel,
          '${model.name} · ${model.release ?? '-'} · ${model.sha256.length > 12 ? model.sha256.substring(0, 12) : model.sha256}',
        ),
      if (p.session case final session?)
        (
          'nodes',
          l10n.inferenceNodes,
          l10n.inferenceNodesOnProvider(session.onProvider, session.nodes),
        ),
      ('ort', l10n.inferenceOrtVersion, p.ortWeb ?? p.ortVersion),
      (
        'provider',
        l10n.inferenceProvider,
        p.onGpu ? l10n.inferenceProviderGpu : l10n.inferenceProviderCpu,
      ),
      ('reason', l10n.inferenceReason, inferenceReasonText(l10n, p)),
      (
        'adapter',
        l10n.inferenceAdapter,
        adapter == null
            ? (caps.adapterError ?? l10n.inferenceAdapterNone)
            : adapter.isFallback
            ? l10n.inferenceAdapterSoftware(adapter.label)
            : adapter.label,
      ),
      ('secure', l10n.inferenceSecureContext, yesNo(caps.secureContext)),
      ('isolated', l10n.inferenceIsolated, yesNo(caps.crossOriginIsolated)),
      (
        'threads',
        l10n.inferenceThreads,
        p.threadsNote == 'not-isolated'
            ? l10n.inferenceThreadsNotIsolated(p.threads)
            : '${p.threads}',
      ),
      (
        'verified',
        l10n.inferenceVerified,
        p.ortWeb == null ? l10n.inferenceNotLoaded : yesNo(p.verified),
      ),
    ];
    return Table(
      columnWidths: const {0: IntrinsicColumnWidth()},
      defaultVerticalAlignment: TableCellVerticalAlignment.top,
      children: [
        for (final (id, label, value) in rows)
          TableRow(
            children: [
              Padding(
                padding: const EdgeInsets.only(right: 16, bottom: 4),
                child: Text(label),
              ),
              Padding(
                padding: const EdgeInsets.only(bottom: 4),
                child: SelectableText(value, key: Key('inference-$id')),
              ),
            ],
          ),
      ],
    );
  }
}
