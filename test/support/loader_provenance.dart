/// A provenance as the hub's ort-web-loader.mjs writes it after a load, with [overrides] on top.
Map<String, Object?> loaderProvenance([
  Map<String, Object?> overrides = const {},
  Map<String, Object?> capabilities = const {},
]) => {
  'schema_version': 1,
  'build': 'jspi',
  'provider': 'webgpu',
  'reason': 'jspi-webgpu',
  'reason_text': 'WebAssembly JSPI exists and a WebGPU adapter answered',
  'build_hash': 'f5ff76292616a62d',
  'path': 'ort/1.31.1-f5ff76292616a62d/',
  'ort_version': '1.31.1',
  'ort_revision': '6af1a932e2286d5c58166085d24c68783033edee',
  'ort_web': '1.31.1',
  'files': {
    'wasm': {
      'file': 'ort-wasm-simd-threaded.jspi.wasm',
      'sha256': 'a' * 64,
      'size': 17974805,
    },
  },
  'verified': true,
  'threads': 2,
  'threads_note': null,
  'capabilities': {
    'secure_context': true,
    'cross_origin_isolated': true,
    'jspi': true,
    'webgpu': true,
    'adapter': {
      'vendor': 'google',
      'architecture': 'swiftshader',
      'device': '',
      'description': 'SwiftShader',
      'is_fallback': true,
    },
    'adapter_error': null,
    'hardware_concurrency': 4,
    ...capabilities,
  },
  'manifest': {'url': 'https://example.org/app/ort/manifest.json'},
  ...overrides,
};
