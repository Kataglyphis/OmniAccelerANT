// inference_worker.mjs: the app's local inference off the UI thread; it plans and loads the hub's ORT Web build, detects in still images and answers in JSON. See docs/source/browser-port.md#architecture
import { createSession, loadOrtWeb, planOrtWeb } from '../javascript/ort-web-loader.mjs';

// ort/, models/ and vision/ sit beside inference/ in the built app, so the app's own directory is the base.
const base = new URL('../', import.meta.url).href;
// DEIM-D-FINE-N: images [1, 3, 640, 640], RGB 0 to 1, stretched; output0 [1, 300, 6] as xyxy, score, class.
const MODEL = 'deim_dfine_n_coco';
const INPUT = 640;
const CLASSES = 80;
let loading = null;
let detector = null;

function load(build) {
  if (!loading) {
    loading = loadOrtWeb({ base, build });
    // A failed load may be retried, a finished one is kept: a worker runs one ORT build.
    loading.catch(() => { loading = null; });
  }
  return loading;
}

function refuse(code, message) {
  return Object.assign(new Error(message), { code });
}

function hex(buffer) {
  return Array.from(new Uint8Array(buffer), (b) => b.toString(16).padStart(2, '0')).join('');
}

// The mirror's manifest entry for the model (hub docs-sites.md § The web manifest).
async function modelEntry() {
  const url = new URL('models/manifest.json', base).href;
  const response = await fetch(url, { cache: 'no-cache' });
  if (!response.ok) throw refuse('model-missing', `${url}: HTTP ${response.status}`);
  const manifest = await response.json().catch(() => null);
  if (!manifest || manifest.schema_version !== 1 || !Array.isArray(manifest.models)) throw refuse('model-missing', `${url} is not a schema 1 model manifest`);
  const entry = manifest.models.find((m) => m && m.name === MODEL);
  if (!entry || !/^models\/[0-9a-f]{64}\/[A-Za-z0-9._-]+$/.test(entry.path || '')) throw refuse('model-missing', `no ${MODEL} in ${url}`);
  return entry;
}

// The model's bytes, checked by size and SHA-256 before ORT sees them; the path carries the hash, so it is the cache key.
async function modelBytes(entry) {
  const url = new URL(entry.path, base).href;
  const cache = self.caches ? await self.caches.open('omni-models').catch(() => null) : null;
  const cached = cache ? await cache.match(url) : undefined;
  const response = cached || await fetch(url);
  if (!response.ok) throw refuse('model-missing', `${url}: HTTP ${response.status}`);
  const bytes = await response.arrayBuffer();
  const actual = hex(await crypto.subtle.digest('SHA-256', bytes));
  if (bytes.byteLength !== entry.size || actual !== entry.sha256) {
    if (cached) await cache.delete(url);
    throw refuse('model-hash-mismatch', `${url}: ${bytes.byteLength} bytes, sha256 ${actual}; the manifest says ${entry.size}, ${entry.sha256}`);
  }
  if (cache && !cached) await cache.put(url, new Response(bytes)).catch(() => {});
  return { bytes: new Uint8Array(bytes), cached: !!cached };
}

async function visionCore() {
  const module = await import('../vision/kataglyphis_vision_core_web.js');
  await module.default();
  return module;
}

async function makeDetector(build) {
  const loaded = await load(build);
  const [entry, vision] = await Promise.all([modelEntry(), visionCore()]);
  const { bytes, cached } = await modelBytes(entry);
  const started = performance.now();
  const session = await createSession(loaded, bytes);
  loaded.provenance.model = { name: entry.name, file: entry.file, sha256: entry.sha256, size: entry.size,
    release: entry.release || null, cached, session_ms: performance.now() - started };
  return { loaded, session, vision, names: vision.classNames(), pre: new vision.Preprocessor(INPUT, INPUT, 'stretch') };
}

// A bitmap's pixels as RGBA; the bitmap is closed, since a camera frame holds video memory until then.
function bitmapPixels(bitmap) {
  const canvas = new OffscreenCanvas(bitmap.width, bitmap.height);
  const context = canvas.getContext('2d', { willReadFrequently: true });
  context.drawImage(bitmap, 0, 0);
  bitmap.close();
  return context.getImageData(0, 0, canvas.width, canvas.height);
}

// The image file's pixels, unpremultiplied and without colour conversion, as a plain decoder gives them.
async function decodeImage(image) {
  return bitmapPixels(await createImageBitmap(new Blob([image]), { premultiplyAlpha: 'none', colorSpaceConversion: 'none' }));
}

async function detectPixels(message, readPixels) {
  detector = detector || makeDetector(message.build ?? null);
  detector.catch(() => { detector = null; });
  const { loaded, session, vision, names, pre } = await detector;
  const ms = {};
  let at = performance.now();
  const pixels = await readPixels();
  ms.decode = performance.now() - at;
  at = performance.now();
  const mapping = pre.run(new Uint8Array(pixels.data.buffer), 'RGBA', pixels.width, pixels.height, 0, 0);
  const tensor = new loaded.ort.Tensor('float32', pre.tensor, [1, 3, INPUT, INPUT]);
  ms.preprocess = performance.now() - at;
  at = performance.now();
  const output = (await session.run({ [session.inputNames[0]]: tensor })).output0;
  const data = await output.getData();
  ms.run = performance.now() - at;
  at = performance.now();
  const rows = vision.decode(Uint32Array.from(output.dims), data, message.threshold ?? 0.4, mapping, false, CLASSES);
  mapping.free();
  const detections = [];
  for (let i = 0; i < rows.length; i += 6) {
    detections.push({ box: [rows[i], rows[i + 1], rows[i + 2], rows[i + 3]], score: rows[i + 4], class: rows[i + 5], label: names[rows[i + 5]] });
  }
  ms.postprocess = performance.now() - at;
  return { provenance: loaded.provenance, width: pixels.width, height: pixels.height, detections, ms };
}

const OPS = {
  async plan(message) {
    return { provenance: (await planOrtWeb({ base, build: message.build ?? null })).provenance };
  },
  async load(message) {
    const loaded = await load(message.build ?? null);
    if (message.build && message.build !== loaded.provenance.build) throw refuse('already-loaded', `build ${loaded.provenance.build} is loaded already`);
    return { provenance: loaded.provenance };
  },
  async detect(message, carried) {
    if (!(carried.image instanceof ArrayBuffer)) throw refuse('no-image', 'a detect step carries the image file as an ArrayBuffer');
    return detectPixels(message, () => decodeImage(carried.image));
  },
  // A camera frame, transferred as an ImageBitmap the page grabbed from the playing video.
  async detectFrame(message, carried) {
    if (!(carried.frame instanceof ImageBitmap)) throw refuse('no-frame', 'a detectFrame step carries the frame as an ImageBitmap');
    return detectPixels(message, async () => bitmapPixels(carried.frame));
  },
};

function refusal(error) {
  return { code: (error && (error.code || error.name)) || 'error', message: String((error && error.message) || error) };
}

// A step is a JSON string, or { request: <JSON string>, image: <ArrayBuffer> } or { request, frame: <ImageBitmap> }.
self.onmessage = async (event) => {
  let message = {};
  try {
    const carried = typeof event.data === 'string' ? { request: event.data } : event.data;
    message = JSON.parse(carried.request);
    const op = OPS[message.op];
    if (!op) throw refuse('unknown-op', `no operation ${message.op}`);
    self.postMessage(JSON.stringify({ id: message.id, ok: true, ...(await op(message, carried)) }));
  } catch (error) {
    self.postMessage(JSON.stringify({ id: message.id ?? null, ok: false, error: refusal(error), provenance: (error && error.provenance) || null }));
  }
};
