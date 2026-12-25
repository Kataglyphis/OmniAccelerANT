// inference_worker.mjs: the app's local inference off the UI thread; it plans and loads the hub's ORT Web build, detects in still images, chats with a GenAI model or an endpoint, runs the agent loop and answers in JSON. See docs/source/browser-port.md#architecture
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

// The mirror's web manifest (hub docs-sites.md § The web manifest), revalidated on each read.
async function manifestModels() {
  const url = new URL('models/manifest.json', base).href;
  const response = await fetch(url, { cache: 'no-cache' });
  if (!response.ok) throw refuse('model-missing', `${url}: HTTP ${response.status}`);
  const manifest = await response.json().catch(() => null);
  if (!manifest || manifest.schema_version !== 1 || !Array.isArray(manifest.models)) throw refuse('model-missing', `${url} is not a schema 1 model manifest`);
  return { url, models: manifest.models };
}

// The mirror's manifest entry for the model.
async function modelEntry() {
  const { url, models } = await manifestModels();
  const entry = models.find((m) => m && m.name === MODEL);
  if (!entry || !/^models\/[0-9a-f]{64}\/[A-Za-z0-9._-]+$/.test(entry.path || '')) throw refuse('model-missing', `no ${MODEL} in ${url}`);
  return entry;
}

// The body read chunk by chunk, so a large file reports its progress; without a reader it is read whole.
async function bodyBytes(response, onBytes) {
  if (!onBytes || !response.body) return response.arrayBuffer();
  const reader = response.body.getReader();
  const chunks = [];
  let size = 0;
  for (;;) {
    const { done, value } = await reader.read();
    if (done) break;
    chunks.push(value);
    size += value.byteLength;
    onBytes(value.byteLength);
  }
  const bytes = new Uint8Array(size);
  let at = 0;
  for (const chunk of chunks) { bytes.set(chunk, at); at += chunk.byteLength; }
  return bytes.buffer;
}

// The model's bytes, checked by size and SHA-256 before ORT sees them; the path carries the hash, so it is the cache key.
async function modelBytes(entry, onBytes = null) {
  const url = new URL(entry.path, base).href;
  const cache = self.caches ? await self.caches.open('omni-models').catch(() => null) : null;
  const cached = cache ? await cache.match(url) : undefined;
  const response = cached || await fetch(url);
  if (!response.ok) throw refuse('model-missing', `${url}: HTTP ${response.status}`);
  const bytes = await bodyBytes(response, onBytes);
  const actual = hex(await crypto.subtle.digest('SHA-256', bytes));
  if (bytes.byteLength !== entry.size || actual !== entry.sha256) {
    if (cached) await cache.delete(url);
    throw refuse('model-hash-mismatch', `${url}: ${bytes.byteLength} bytes, sha256 ${actual}; the manifest says ${entry.size}, ${entry.sha256}`);
  }
  if (cache && !cached) await cache.put(url, new Response(bytes)).catch(() => {});
  return { bytes: new Uint8Array(bytes), cached: !!cached };
}

// Refuses a download the origin's quota cannot keep, before its first byte: a full Cache Storage would fetch 141 MB on every visit.
async function checkStorage(files) {
  const cache = self.caches ? await self.caches.open('omni-models').catch(() => null) : null;
  let missing = 0;
  for (const f of files) {
    if (!cache || !(await cache.match(new URL(f.path, base).href))) missing += f.size;
  }
  const storage = self.navigator && self.navigator.storage;
  if (!missing || !storage || !storage.estimate) return;
  const { quota, usage } = await storage.estimate().catch(() => ({}));
  if (typeof quota !== 'number') return;
  const free = Math.max(0, quota - (usage || 0));
  const size = (n) => (n >= 1e6 ? `${(n / 1e6).toFixed(0)} MB` : `${Math.ceil(n / 1e3)} kB`);
  if (free < missing) throw refuse('storage-quota', `the model needs ${size(missing)}, the browser lets this site keep ${size(free)} more`);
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

// The detector's build: an explicit build (the loader check's), else the visitor's backend choice as the text model's.
async function detectorBuild(message) {
  if (message.build) return message.build;
  return message.backend ? (await textBuild(message.backend)).build : null;
}

async function detectPixels(message, readPixels) {
  detector = detector || detectorBuild(message).then(makeDetector);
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
  const rows = vision.decode(Uint32Array.from(output.dims), data, message.threshold, mapping, false, CLASSES);
  mapping.free();
  const detections = [];
  for (let i = 0; i < rows.length; i += 6) {
    detections.push({ box: [rows[i], rows[i + 1], rows[i + 2], rows[i + 3]], score: rows[i + 4], class: rows[i + 5], label: names[rows[i + 5]] });
  }
  ms.postprocess = performance.now() - at;
  // On the asking page's clock, so that its Profiling page can place these steps.
  const ended = performance.timeOrigin + performance.now() - (message.origin ?? performance.timeOrigin);
  return { provenance: loaded.provenance, width: pixels.width, height: pixels.height, detections, ms, ended };
}

// The text AI: one GenAI model directory from the manifest, OxidANT's WebChat (template, llguidance) over the hub's loop.
let text = null;
let textModel = null;
// The answers and agent runs under way, by request id: how to abort one, and whether the loaded model answers it.
const running = new Map();
const agents = new Map();
const GENAI_PATH = /^models\/[0-9a-f]{64}\/[A-Za-z0-9._-]+\/[A-Za-z0-9._-]+$/;

// The genai entry of that name, or the first one, its files checked to lie below its archive's hash as the mirror writes them.
async function textEntry(name = null) {
  const { url, models } = await manifestModels();
  const entry = models.find((m) => m && m.kind === 'genai' && (name === null || m.name === name));
  const files = (entry && Array.isArray(entry.files)) ? entry.files : [];
  const prefix = entry ? `models/${entry.sha256}/` : '';
  if (!entry || !files.length || !files.every((f) => GENAI_PATH.test(f.path || '') && f.path.startsWith(prefix))) {
    throw refuse('model-missing', `no GenAI model directory${name === null ? '' : ` ${name}`} in ${url}`);
  }
  if (!files.some((f) => f.file === 'genai_config.json') || !files.some((f) => f.file === 'tokenizer.json')) {
    throw refuse('model-missing', `${entry.name} in ${url} lacks genai_config.json or tokenizer.json`);
  }
  return entry;
}

function textSummary(entry) {
  return { name: entry.name, release: entry.release || null, sha256: entry.sha256, files: entry.files.length,
    bytes: entry.files.reduce((total, f) => total + f.size, 0) };
}

// The memory figures the page warns on: navigator.deviceMemory where the browser tells it, and whether this is iOS.
function deviceInfo() {
  const nav = self.navigator || {};
  const ios = /iPad|iPhone|iPod/.test(nav.userAgent || '') || (/Macintosh/.test(nav.userAgent || '') && nav.maxTouchPoints > 1);
  return { memory_gb: typeof nav.deviceMemory === 'number' ? nav.deviceMemory : null, ios };
}

// auto: WebGPU only when a real adapter answers, since a software one is slower than the CPU build; else the CPU build.
async function textBuild(backend) {
  if (backend === 'cpu') return { build: 'cpu', plan: await planOrtWeb({ base, build: 'cpu' }) };
  const plan = await planOrtWeb({ base, build: null });
  const caps = plan.provenance.capabilities || {};
  const real = plan.provenance.provider === 'webgpu' && caps.adapter && !caps.adapter.is_fallback;
  if (backend === 'webgpu') {
    if (plan.provenance.provider !== 'webgpu') throw Object.assign(refuse('no-webgpu', `WebGPU is unavailable here: ${plan.provenance.reason_text || plan.provenance.reason}`), { provenance: plan.provenance });
    return { build: plan.provenance.build, plan };
  }
  return real ? { build: plan.provenance.build, plan } : { build: 'cpu', plan: await planOrtWeb({ base, build: 'cpu' }) };
}

// A file of this app that did not arrive. Firefox remembers a failed import, so the page ends the worker on this code.
function missingPart(error) {
  throw refuse('part-missing', `a part of this page did not load: ${(error && error.message) || error}`);
}

// text_web's wasm and OxidANT's loop driver, once per worker.
let agentModules = null;
function loopModules() {
  if (!agentModules) {
    agentModules = Promise.all([import('../text/kataglyphis_text_web.js'), import('../text/text-web-agent.mjs')])
      .then(async ([wasm, agent]) => { await wasm.default(); return { wasm, agent }; }).catch(missingPart);
    agentModules.catch(() => { agentModules = null; });
  }
  return agentModules;
}

async function textChat(tokenizerBytes, configText, templateText, genaiConfigText) {
  const { wasm, agent } = await loopModules();
  // GenAI reads chat_template.jinja first and the tokenizer config's template otherwise.
  const template = templateText ?? (JSON.parse(configText || '{}').chat_template || '');
  return { wasm, agent, chat: new wasm.WebChat(tokenizerBytes, template, genaiConfigText) };
}

async function makeText(message, progress) {
  const entry = await textEntry(message.model ?? null);
  const { build } = await textBuild(message.backend || 'auto');
  const [loaded, gen] = await Promise.all([load(build), import('../javascript/ort-web-generate.mjs').catch(missingPart)]);
  const total = entry.files.reduce((sum, f) => sum + f.size, 0);
  await checkStorage(entry.files);
  let done = 0;
  let cached = true;
  const bytes = {};
  for (const f of entry.files) {
    const got = await modelBytes(f, (n) => { done += n; progress({ bytes: done, total }); });
    if (got.cached) { done += f.size; progress({ bytes: done, total }); } else cached = false;
    bytes[f.file] = got.bytes;
  }
  const textOf = (name) => (bytes[name] ? new TextDecoder().decode(bytes[name]) : null);
  const spec = gen.decoderSpec(JSON.parse(textOf('genai_config.json')));
  if (!bytes[spec.filename]) throw refuse('model-missing', `${entry.name} has no ${spec.filename}`);
  // Weights beside the graph go to ORT as external data under the name the graph gives them.
  const externalData = Object.keys(bytes).filter((name) => name.startsWith(`${spec.filename}.`)).map((name) => ({ path: name, data: bytes[name] }));
  const { wasm, agent, chat } = await textChat(bytes['tokenizer.json'], textOf('tokenizer_config.json'), textOf('chat_template.jinja'), textOf('genai_config.json'));
  const started = performance.now();
  const session = await createSession(loaded, bytes[spec.filename], { options: { ...gen.sessionOptions(spec, loaded.provenance.provider), externalData } });
  loaded.provenance.model = { ...textSummary(entry), cached, session_ms: performance.now() - started };
  return { loaded, session, spec, chat, wasm, agent, gen, entry };
}

// Another model replaces the loaded one once no answer runs on it; the old session's memory goes back first.
async function loadText(message, progress) {
  const want = message.model ?? null;
  if (text && want !== textModel) {
    if ([...running.values()].some((run) => run.local)) throw refuse('busy', 'an answer is running on the loaded text model');
    const old = text;
    text = null;
    await old.then(async (t) => { await t.session.release(); t.chat.free(); }, () => {});
  }
  if (!text) {
    textModel = want;
    text = makeText(message, progress);
    text.catch(() => { text = null; });
  }
  return text;
}

// One task's pause: ORT's CPU run resolves in microtasks, so without it a cancel message would wait for the whole answer.
const yieldChannel = new MessageChannel();
function nextTask() {
  return new Promise((resolve) => { yieldChannel.port1.onmessage = () => resolve(); yieldChannel.port2.postMessage(0); });
}

// The session as the loop sees it, each run after a pause in which the worker reads its other messages.
function yielding(session) {
  return { inputNames: session.inputNames, outputNames: session.outputNames, run: async (feeds) => { await nextTask(); return session.run(feeds); } };
}

// OxidANT's read tools (src/agent_tools.rs), answered as it answers them on a target without their data.
const READ_UNAVAILABLE = {
  detection_history: 'this build has no webcam pipeline',
  webcam_status: 'this build has no webcam pipeline',
  image_detection_status: 'the web build detects still images in its worker',
  esp32_status: 'the ESP32 bridge needs a desktop build',
};

function readTool(call) {
  const reason = READ_UNAVAILABLE[call.name];
  return reason === undefined ? undefined : JSON.stringify({ available: false, reason: `not available on this target: ${reason}` });
}

// What a run needs: the loaded model, or for `remote` ({url, model, apiKey}) the loop's files and the hub's client.
async function runParts(remote) {
  if (remote) {
    const [loop, client] = await Promise.all([loopModules(), import('../javascript/endpoint-generate.mjs').catch(missingPart)]);
    return { ...loop, model: { gen: client.endpointGen(remote) } };
  }
  const { loaded, gen, session, spec, chat, wasm, agent } = await text;
  return { wasm, agent, model: { gen, ort: loaded.ort, session: yielding(session), spec, chat }, provenance: loaded.provenance };
}

// One run of OxidANT's loop on the loaded model or on `message.endpoint`. `reply` is its last reply, `by` who answered.
async function loopRun(message, request) {
  const remote = message.endpoint || null;
  if (!text && !remote) throw refuse('not-loaded', 'load the text model first');
  const abort = new AbortController();
  running.set(message.id, { abort, local: !remote });
  const by = remote ? { answered_by: 'endpoint', model: remote.model ?? null } : { answered_by: 'local' };
  try {
    // A Stop ends the answer at once, also while its files load or never come; then nothing goes to the server. While
    // this script itself is on its way, the page does that (inference_worker_web.dart, giveUp).
    const stopped = new Promise((resolve) => { abort.signal.addEventListener('abort', () => resolve(null)); });
    const parts = await Promise.race([runParts(remote), stopped]);
    if (!parts) {
      request.onEvent({ kind: 'done', finish: 'cancelled' });
      return { reply: { finish_reason: 'cancelled' }, by };
    }
    const run = parts.agent.agentRun({ ...parts.model, wasm: parts.wasm, messages: message.messages || [], ...request });
    agents.set(message.id, run);
    abort.signal.addEventListener('abort', () => run.cancel());
    const reply = await run.done;
    return { reply, by: parts.provenance ? { ...by, provenance: parts.provenance } : by };
  } finally {
    agents.delete(message.id);
    running.delete(message.id);
  }
}

// A chat answer from an endpoint: one turn of the agent's loop without tools, so its limits, its thinking and its refusals are the same.
async function endpointAnswer(message) {
  const generation = message.options || {};
  let failure = null;
  const { reply, by } = await loopRun(message, {
    // The answer has its own token limit, and the client's for a silence; the budgets of an agent run would cut a long one.
    options: { generation, max_steps: 1, max_tokens: Math.max(1, generation.max_new_tokens), max_millis: 2 ** 31 - 1 },
    onEvent: (event) => {
      if (event.kind === 'piece') self.postMessage(JSON.stringify({ id: message.id, done: false, text: event.text }));
      if (event.kind === 'failed') failure = refuse(event.failure_kind, event.message);
    } });
  if (failure) throw failure;
  // The page has the words already, piece by piece.
  const { finish_reason: stop_reason, ...figures } = { ...reply, text: undefined };
  return { done: true, ...by, stop_reason, ...figures };
}

const OPS = {
  async plan(message) {
    return { provenance: (await planOrtWeb({ base, build: await detectorBuild(message) })).provenance };
  },
  async load(message) {
    const loaded = await load(await detectorBuild(message));
    if (message.build && message.build !== loaded.provenance.build) throw refuse('already-loaded', `build ${loaded.provenance.build} is loaded already`);
    return { provenance: loaded.provenance };
  },
  // The detector's class names by id, for the camera's class filter; only the small vision core is fetched.
  async classNames() {
    return { classes: Array.from((await visionCore()).classNames()) };
  },
  async detect(message, carried) {
    if (!(carried.image instanceof ArrayBuffer)) throw refuse('no-image', 'a detect step carries the image file as an ArrayBuffer');
    return detectPixels(message, () => decodeImage(carried.image));
  },
  // What the text model costs before anything is fetched: its size, the build it would get and the device's memory.
  async planText(message) {
    const [entry, { plan }] = await Promise.all([textEntry(message.model ?? null), textBuild(message.backend || 'auto')]);
    return { provenance: plan.provenance, text: textSummary(entry), device: deviceInfo() };
  },
  // Fetches and checks every file, keeps them in Cache Storage and opens the session; progress goes out as it comes.
  async loadText(message) {
    const progress = (p) => self.postMessage(JSON.stringify({ id: message.id, done: false, progress: p }));
    const { loaded, entry } = await loadText(message, progress);
    return { provenance: loaded.provenance, text: textSummary(entry), device: deviceInfo() };
  },
  // One chat answer: from `endpoint` when the step names one, else from the loaded model.
  async generate(message) {
    if (message.endpoint) return endpointAnswer(message);
    if (!text) throw refuse('not-loaded', 'load the text model first');
    const { loaded, session, spec, chat, agent, gen } = await text;
    const abort = new AbortController();
    running.set(message.id, { abort, local: true });
    try {
      // OpenAI-style tools go to the model's own chat template; a schema or a forced call runs under llguidance.
      const tools = Array.isArray(message.tools) && message.tools.length ? message.tools : null;
      let piece = '';
      const send = (token) => { self.postMessage(JSON.stringify({ id: message.id, done: false, token, text: piece })); piece = ''; };
      // Each token goes out with the text it completed, so the page streams and counts tokens.
      const counted = { generate: (args) => gen.generate({ ...args, onToken: (id) => { args.onToken(id); send(id); } }) };
      const started = performance.now();
      const result = await agent.chatGenerate({ gen: counted, ort: loaded.ort, session: yielding(session), spec, chat, messages: message.messages || [], tools,
        options: message.options || {}, signal: abort.signal, onText: (t) => { piece += t; } });
      // What the turn held back until its end, such as a stop string's rest, goes out before done.
      if (piece) send(null);
      return { done: true, provenance: loaded.provenance, ms: performance.now() - started, stop_reason: result.finish_reason, tool_calls: result.tool_calls,
        thinking_chars: result.thinking_chars, thinking: result.thinking, prompt_tokens: result.prompt_tokens, completion_tokens: result.completion_tokens,
        time_to_first_token_ms: result.time_to_first_token_ms, decode_tokens_per_s: result.decode_tokens_per_s, run_ms: result.run_ms };
    } finally {
      running.delete(message.id);
    }
  },
  // One agent run: the family's loop in this worker, its events streamed; an act waits for agentDecide from the page.
  async agent(message) {
    const { by } = await loopRun(message, { tools: message.tools || [], options: message.options || {}, readTool,
      onEvent: (event) => self.postMessage(JSON.stringify({ id: message.id, done: false, event })) });
    return { done: true, ...by };
  },
  // The page's answer to a running agent: approve or deny a call, or an approved act's result.
  async agentDecide(message) {
    const run = agents.get(message.target);
    if (!run) return { decided: false };
    if (message.decision === 'approve') run.approve(message.call_id);
    else if (message.decision === 'deny') run.deny(message.call_id, message.reason ?? null);
    else if (message.decision === 'result') run.toolResult(message.call_id, message.ok === true, String(message.content ?? ''));
    else throw refuse('invalid-decision', `no agent decision ${message.decision}`);
    return { decided: true };
  },
  // Ends a running generate after its current token (stop_reason cancelled), or an agent run (finish cancelled).
  async cancel(message) {
    const run = running.get(message.target);
    if (run) run.abort.abort();
    return { cancelled: !!run };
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
    self.postMessage(JSON.stringify({ id: message.id ?? null, ok: false, done: true, error: refusal(error), provenance: (error && error.provenance) || null }));
  }
};
