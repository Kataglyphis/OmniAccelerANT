import 'package:omni_accelerant/src/camera/local_camera_api.dart';

import 'dart:typed_data';

/// Why the hub's ORT Web loader chose its build: the codes of `REASONS` in `ort-web-loader.mjs`.
enum InferenceReason {
  jspiWebgpu('jspi-webgpu'),
  noJspi('no-jspi'),
  noSecureContext('no-secure-context'),
  noWebgpu('no-webgpu'),
  noAdapter('no-adapter'),
  adapterError('adapter-error'),
  adapterTimeout('adapter-timeout'),
  requested('requested'),
  unknown('');

  const InferenceReason(this.code);

  /// The loader's code for this reason.
  final String code;

  /// The reason a [code] names; [unknown] for one this app does not know yet.
  static InferenceReason fromCode(String? code) => values.firstWhere(
    (reason) => reason.code == code && reason != unknown,
    orElse: () => unknown,
  );
}

String _string(Map<String, Object?> json, String key) =>
    json[key] is String ? json[key]! as String : '';

String? _optional(Map<String, Object?> json, String key) =>
    json[key] is String ? json[key]! as String : null;

bool _flag(Map<String, Object?> json, String key) => json[key] == true;

Map<String, Object?> _map(Map<String, Object?> json, String key) =>
    json[key] is Map ? (json[key]! as Map).cast<String, Object?>() : const {};

/// The GPU adapter WebGPU handed out, as the browser describes it.
class GpuAdapter {
  const GpuAdapter({
    required this.vendor,
    required this.architecture,
    required this.description,
    required this.isFallback,
  });

  factory GpuAdapter.fromJson(Map<String, Object?> json) => GpuAdapter(
    vendor: _string(json, 'vendor'),
    architecture: _string(json, 'architecture'),
    description: _string(json, 'description'),
    isFallback: _flag(json, 'is_fallback'),
  );

  final String vendor;
  final String architecture;
  final String description;

  /// A software adapter, such as SwiftShader, that proves the code path and not a GPU.
  final bool isFallback;

  /// Vendor, architecture and description, the empty ones left out.
  String get label => [
    vendor,
    architecture,
    description,
  ].where((part) => part.isNotEmpty).join(' · ');
}

/// What the loader probed in the browser before it chose a build.
class InferenceCapabilities {
  const InferenceCapabilities({
    required this.secureContext,
    required this.crossOriginIsolated,
    required this.jspi,
    required this.webgpu,
    required this.adapter,
    required this.adapterError,
    required this.hardwareConcurrency,
  });

  factory InferenceCapabilities.fromJson(Map<String, Object?> json) {
    final adapter = _map(json, 'adapter');
    return InferenceCapabilities(
      secureContext: _flag(json, 'secure_context'),
      crossOriginIsolated: _flag(json, 'cross_origin_isolated'),
      jspi: _flag(json, 'jspi'),
      webgpu: _flag(json, 'webgpu'),
      adapter: adapter.isEmpty ? null : GpuAdapter.fromJson(adapter),
      adapterError: _optional(json, 'adapter_error'),
      hardwareConcurrency: json['hardware_concurrency'] is int
          ? json['hardware_concurrency']! as int
          : 1,
    );
  }

  final bool secureContext;
  final bool crossOriginIsolated;
  final bool jspi;
  final bool webgpu;
  final GpuAdapter? adapter;
  final String? adapterError;
  final int hardwareConcurrency;
}

/// The loader's provenance JSON: the ORT build chosen, why, and what it was checked against.
class InferenceProvenance {
  const InferenceProvenance({
    required this.build,
    required this.provider,
    required this.reason,
    required this.reasonCode,
    required this.buildHash,
    required this.ortVersion,
    required this.ortWeb,
    required this.verified,
    required this.threads,
    required this.threadsNote,
    required this.capabilities,
    required this.json,
    this.model,
    this.session,
  });

  factory InferenceProvenance.fromJson(Map<String, Object?> json) =>
      InferenceProvenance(
        build: _string(json, 'build'),
        provider: _string(json, 'provider'),
        reason: InferenceReason.fromCode(_optional(json, 'reason')),
        reasonCode: _string(json, 'reason'),
        buildHash: _string(json, 'build_hash'),
        ortVersion: _string(json, 'ort_version'),
        ortWeb: _optional(json, 'ort_web'),
        verified: _flag(json, 'verified'),
        threads: json['threads'] is int ? json['threads']! as int : 1,
        threadsNote: _optional(json, 'threads_note'),
        capabilities: InferenceCapabilities.fromJson(
          _map(json, 'capabilities'),
        ),
        json: json,
        model: _map(json, 'model').isEmpty
            ? null
            : InferenceModel.fromJson(_map(json, 'model')),
        session: _map(json, 'session').isEmpty
            ? null
            : InferenceSession.fromJson(_map(json, 'session')),
      );

  /// `jspi`, `asyncify` or `cpu`.
  final String build;

  /// ORT's execution provider: `webgpu` or `wasm`.
  final String provider;
  final InferenceReason reason;

  /// The loader's own code, kept for a reason this app does not know yet.
  final String reasonCode;
  final String buildHash;

  /// The ORT version of the staged build, from its manifest.
  final String ortVersion;

  /// The version the loaded bundle reports; `null` before the build is loaded.
  final String? ortWeb;

  /// Whether every file of the build matched its SHA-256 before ORT saw it.
  final bool verified;
  final int threads;

  /// `not-isolated` when the page runs one thread for want of cross-origin isolation.
  final String? threadsNote;
  final InferenceCapabilities capabilities;

  /// The whole JSON, for the hand protocol and a copy button.
  final Map<String, Object?> json;

  /// The model, once a detection ran.
  final InferenceModel? model;

  /// The session's node placements, once a detection ran.
  final InferenceSession? session;

  /// Whether the build runs on the GPU.
  bool get onGpu => provider == 'webgpu';

  /// Whether this is the CPU build chosen for want of WebGPU, not on request.
  bool get isFallback => build == 'cpu' && reason != InferenceReason.requested;
}

/// One box the detector found, in the image's own pixels.
class Detection {
  const Detection({
    required this.x1,
    required this.y1,
    required this.x2,
    required this.y2,
    required this.score,
    required this.classId,
    required this.label,
  });

  factory Detection.fromJson(Map<String, Object?> json) {
    final box = (json['box'] is List ? json['box']! as List : const [])
        .map((v) => v is num ? v.toDouble() : 0.0)
        .toList();
    return Detection(
      x1: box.isNotEmpty ? box[0] : 0,
      y1: box.length > 1 ? box[1] : 0,
      x2: box.length > 2 ? box[2] : 0,
      y2: box.length > 3 ? box[3] : 0,
      score: json['score'] is num ? (json['score']! as num).toDouble() : 0,
      classId: json['class'] is num ? (json['class']! as num).toInt() : -1,
      label: json['label'] is String ? json['label']! as String : '',
    );
  }

  final double x1;
  final double y1;
  final double x2;
  final double y2;
  final double score;
  final int classId;

  /// The COCO name, from OxidANT's vision_core.
  final String label;
}

/// What one still image gave: its size, the boxes and the time of each step.
class ImageDetection {
  const ImageDetection({
    required this.width,
    required this.height,
    required this.detections,
    required this.ms,
    this.endedMs,
    this.engine,
    this.model = '',
  });

  factory ImageDetection.fromJson(Map<String, Object?> json) => ImageDetection(
    width: json['width'] is int ? json['width']! as int : 0,
    height: json['height'] is int ? json['height']! as int : 0,
    detections: [
      for (final item
          in json['detections'] is List
              ? json['detections']! as List
              : const [])
        if (item is Map) Detection.fromJson(item.cast<String, Object?>()),
    ],
    ms: {
      for (final entry
          in (json['ms'] is Map ? json['ms']! as Map : const {}).entries)
        if (entry.value is num) '${entry.key}': (entry.value as num).toDouble(),
    },
    endedMs: json['ended'] is num ? (json['ended']! as num).toDouble() : null,
    engine: json['engine'] is String ? json['engine']! as String : null,
  );

  final int width;
  final int height;
  final List<Detection> detections;

  /// Milliseconds per step: decode, preprocess, run and postprocess.
  final Map<String, double> ms;

  /// When the browser's worker had it, on the page's `performance.now()`; null without a worker.
  final double? endedMs;

  /// The engine that ran the image, such as `ort on directml`; `null` where the build cannot name it.
  final String? engine;

  /// The detector's file; empty where the build cannot name it.
  final String model;

  /// The whole time for the image.
  double get totalMs => ms.values.fold(0, (a, b) => a + b);
}

/// The model the detector ran, from the mirror's web manifest.
class InferenceModel {
  const InferenceModel({
    required this.name,
    required this.sha256,
    required this.size,
    required this.release,
  });

  factory InferenceModel.fromJson(Map<String, Object?> json) => InferenceModel(
    name: _string(json, 'name'),
    sha256: _string(json, 'sha256'),
    size: json['size'] is int ? json['size']! as int : 0,
    release: _optional(_map(json, 'release'), 'tag'),
  );

  final String name;
  final String sha256;
  final int size;

  /// The ModelANT release tag, or `null` for a model from elsewhere.
  final String? release;
}

/// Where ORT put the session's nodes, from its placement log.
class InferenceSession {
  const InferenceSession({
    required this.onProvider,
    required this.nodes,
    required this.proven,
  });

  factory InferenceSession.fromJson(Map<String, Object?> json) =>
      InferenceSession(
        onProvider: json['on_provider'] is int
            ? json['on_provider']! as int
            : 0,
        nodes: json['nodes'] is int ? json['nodes']! as int : 0,
        proven: _flag(json, 'proven'),
      );

  /// Nodes on the build's own provider.
  final int onProvider;
  final int nodes;

  /// Whether any node ran on the build's provider; ORT moves the rest to the CPU without a word.
  final bool proven;
}

/// The worker's answer to one step: what the loader chose, and a refusal when the step failed.
class InferenceProbe {
  const InferenceProbe({
    this.provenance,
    this.errorCode,
    this.errorMessage,
    this.detection,
    this.classNames = const <String>[],
  });

  /// A refusal without provenance, such as a worker that did not start.
  const InferenceProbe.refused(String code, String message)
    : this(errorCode: code, errorMessage: message);

  /// The worker's JSON reply: `{ok, provenance, error: {code, message}}`.
  factory InferenceProbe.fromReply(Map<String, Object?> reply) {
    final provenance = _map(reply, 'provenance');
    final error = _map(reply, 'error');
    return InferenceProbe(
      provenance: provenance.isEmpty
          ? null
          : InferenceProvenance.fromJson(provenance),
      errorCode: reply['ok'] == true ? null : _string(error, 'code'),
      errorMessage: reply['ok'] == true ? null : _string(error, 'message'),
      detection: reply['ok'] == true && reply['detections'] is List
          ? ImageDetection.fromJson(reply)
          : null,
      classNames: reply['ok'] == true && reply['classes'] is List
          ? <String>[
              for (final name in reply['classes']! as List)
                if (name is String) name,
            ]
          : const <String>[],
    );
  }

  final InferenceProvenance? provenance;
  final String? errorCode;
  final String? errorMessage;

  /// What a detect step found.
  final ImageDetection? detection;

  /// The detector's class names by id, from a `classNames` step; empty from any other.
  final List<String> classNames;

  bool get ok => errorCode == null;
}

/// The code a native build answers with: its detector is the Rust core's, not ORT Web.
const String notWebCode = 'not-web';

/// Local inference behind one interface: in the browser a module worker with the hub's ORT Web, natively a refusal.
abstract interface class InferenceBackend {
  /// The ORT build this browser gets and why; nothing of the build is fetched.
  Future<InferenceProbe> plan();

  /// Fetches the planned build, checks each file's SHA-256 and loads it.
  Future<InferenceProbe> load();

  /// Detects in [image], an image file's bytes; boxes under [threshold] are left out.
  Future<InferenceProbe> detect(Uint8List image, {required double threshold});

  /// The detector's class names by id, as OxidANT's vision core names them, for the camera's class filter.
  Future<InferenceProbe> classNames();

  /// Detects in [frame] from `LocalCamera.grab`; the backend takes it over and frees it.
  Future<InferenceProbe> detectFrame(
    CameraFrame frame, {
    required double threshold,
  });

  /// Ends the worker.
  void dispose();
}
