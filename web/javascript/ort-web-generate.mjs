// ort-web-generate.mjs: text generation over a GenAI model directory's decoder on ORT Web, with its KV cache, greedy or seeded sampling and an optional grammar's token mask. See the hub's docs-sites.md § Generating text with ORT Web

/** A refusal: `code` is the text contract's error name (language-ai.md § The text contract). */
export class TextGenerationError extends Error {
  constructor(code, message) {
    super(message);
    this.name = 'TextGenerationError';
    this.code = code;
  }
}

function invalid(message) {
  return new TextGenerationError('invalid_options', message);
}

function nameFor(template, layer) {
  return String(template).replace('%d', String(layer));
}

/** The decoder's tensor names, cache shape, context and end tokens, read from genai_config.json. */
export function decoderSpec(genaiConfig) {
  const model = (genaiConfig && genaiConfig.model) || {};
  const decoder = model.decoder || {};
  const inputs = decoder.inputs || {};
  const outputs = decoder.outputs || {};
  const layers = decoder.num_hidden_layers;
  const kvHeads = decoder.num_key_value_heads ?? decoder.num_attention_heads;
  const headSize = decoder.head_size;
  for (const [key, value] of Object.entries({ num_hidden_layers: layers, num_key_value_heads: kvHeads, head_size: headSize, context_length: model.context_length })) {
    if (!Number.isInteger(value) || value < 1) throw new TextGenerationError('invalid_model', `genai_config.json: ${key} is ${value}, not a positive integer`);
  }
  const eos = [model.eos_token_id].flat().filter((id) => Number.isInteger(id));
  if (!eos.length) throw new TextGenerationError('invalid_model', 'genai_config.json names no eos_token_id');
  const layer = (template, fallback) => Array.from({ length: layers }, (_, i) => nameFor(template || fallback, i));
  return { filename: decoder.filename || 'model.onnx', layers, kvHeads, headSize, context: model.context_length, eos,
    inputIds: inputs.input_ids || 'input_ids', attentionMask: inputs.attention_mask || 'attention_mask', positionIds: inputs.position_ids || 'position_ids',
    pastKeys: layer(inputs.past_key_names, 'past_key_values.%d.key'), pastValues: layer(inputs.past_value_names, 'past_key_values.%d.value'),
    logits: outputs.logits || 'logits', presentKeys: layer(outputs.present_key_names, 'present.%d.key'),
    presentValues: layer(outputs.present_value_names, 'present.%d.value') };
}

function isObject(value) {
  return value !== null && typeof value === 'object' && !Array.isArray(value);
}

// The text contract's defaults (OxidANT's GenerationOptions): temperature 0 is greedy and ignores top_p and top_k.
export const DEFAULTS = Object.freeze({ temperature: 0, top_p: 1, top_k: 50 });
// GenAI reads a seed as a signed 32-bit integer, so a larger one is refused as there.
const SEED_MAX = 2 ** 31 - 1;

const finite = (value) => typeof value === 'number' && Number.isFinite(value);

/** The contract's checks before any run: the budget, the sampling options, the seed, a schema, stops, the context. */
export function checkRequest(spec, promptIds, options = {}, { decode = null, guide = null } = {}) {
  const budget = options.max_new_tokens;
  if (!Array.isArray(promptIds) || !promptIds.length || !promptIds.every((id) => Number.isInteger(id) && id >= 0)) throw invalid('the prompt has no token ids');
  if (!Number.isInteger(budget) || budget < 1) throw invalid(`max_new_tokens is ${budget}, not a positive integer`);
  const { temperature = DEFAULTS.temperature, top_p: topP = DEFAULTS.top_p, top_k: topK = DEFAULTS.top_k, seed } = options;
  if (!finite(temperature) || temperature < 0) throw invalid(`temperature is ${temperature}, not a finite number of 0 or more`);
  if (!finite(topP) || topP <= 0 || topP > 1) throw invalid(`top_p is ${topP}, not a finite number above 0 and at most 1`);
  if (!Number.isInteger(topK) || topK < 0) throw invalid(`top_k is ${topK}, not an integer of 0 (the whole vocabulary) or more`);
  if (seed !== undefined && seed !== null && !(Number.isInteger(seed) && seed >= 0 && seed <= SEED_MAX)) throw invalid(`seed is ${seed}, not an integer from 0 to ${SEED_MAX}`);
  const stops = options.stop ?? [];
  if (!Array.isArray(stops) || stops.some((s) => typeof s !== 'string' || !s.length || s.includes('\u0000'))) throw invalid('a stop string is empty, not a string or holds a NUL byte');
  const stopIds = options.stop_token_ids ?? [];
  if (!Array.isArray(stopIds) || !stopIds.every((id) => Number.isInteger(id) && id >= 0)) throw invalid('stop_token_ids holds something other than token ids');
  const maxMillis = options.max_millis;
  if (maxMillis !== undefined && maxMillis !== null && !(finite(maxMillis) && maxMillis >= 0)) throw invalid(`max_millis is ${maxMillis}, not a finite number of 0 or more`);
  if (options.json_schema !== undefined && options.json_schema !== null) {
    let schema;
    try { schema = JSON.parse(options.json_schema); } catch { throw invalid('json_schema is not JSON'); }
    if (!isObject(schema)) throw invalid('json_schema is not a JSON object');
    // Without a grammar engine a valid schema is refused by name instead of being ignored.
    if (typeof guide !== 'function') throw new TextGenerationError('json_schema_unsupported', 'no guide was given: a JSON schema cannot be enforced without a grammar engine');
  }
  // A stop string is text, so without the tokenizer's decode it could never match and must not be dropped silently.
  if (stops.length && typeof decode !== 'function') throw new TextGenerationError('stop_unsupported', 'stop strings need a decode callback (the tokenizer)');
  if (promptIds.length + budget > spec.context) {
    throw new TextGenerationError('context_length_exceeded', `${promptIds.length} prompt tokens and ${budget} new ones exceed the context of ${spec.context}`);
  }
}

/** mulberry32: a small 32-bit PRNG, so one seed gives the same draws in every browser. */
export function seededRandom(seed) {
  let state = seed >>> 0;
  return () => {
    state = (state + 0x6d2b79f5) >>> 0;
    let t = Math.imul(state ^ (state >>> 15), 1 | state);
    t = (t + Math.imul(t ^ (t >>> 7), 61 | t)) ^ t;
    return ((t ^ (t >>> 14)) >>> 0) / 4294967296;
  };
}

function lastRow(logits) {
  const vocab = logits.dims[logits.dims.length - 1];
  return logits.data.subarray(logits.data.length - vocab);
}

/** The row with every token the mask's bits leave out at -Infinity; bit `id & 31` of word `id >> 5` allows `id`, as llguidance lays it out. */
export function maskRow(row, mask) {
  const out = Float32Array.from(row);
  let allowed = 0;
  for (let id = 0; id < out.length; id++) {
    if ((mask[id >>> 5] >>> (id & 31)) & 1) allowed += 1;
    else out[id] = -Infinity;
  }
  if (!allowed) throw new TextGenerationError('generation_failed', 'the grammar allows no token of the vocabulary');
  return out;
}

/** The guide's constraint for a schema; one the grammar compiler refuses is generation_failed, as GenAI reports it. */
function constraintFor(guide, schema) {
  if (schema === undefined || schema === null) return null;
  try { return guide(schema); } catch (error) { throw new TextGenerationError('generation_failed', `the grammar compiler refused the schema: ${(error && error.message) || error}`); }
}

function argmax(row) {
  let best = 0;
  // Strictly greater, so a tie keeps the lowest id, as GenAI's top-1 does.
  for (let i = 1; i < row.length; i++) if (row[i] > row[best]) best = i;
  return best;
}

/** One draw from the last row: temperature, then top_k, then top_p over what is left, then the seeded draw. */
export function sampleToken(row, { temperature, top_p: topP, top_k: topK }, random) {
  if (temperature === 0) return argmax(row);
  // Highest logit first, a tie in id order, so the candidate list and hence the draw are the same everywhere.
  let ids = Array.from(row.keys()).sort((a, b) => row[b] - row[a] || a - b);
  if (topK > 0) ids = ids.slice(0, topK);
  const top = row[ids[0]] / temperature;
  const weights = ids.map((id) => Math.exp(row[id] / temperature - top));
  const total = weights.reduce((a, b) => a + b, 0);
  let kept = ids.length;
  let mass = 0;
  // The nucleus: the fewest candidates whose probability reaches top_p.
  for (let i = 0; i < ids.length; i++) { mass += weights[i] / total; if (mass >= topP) { kept = i + 1; break; } }
  const nucleus = weights.slice(0, kept).reduce((a, b) => a + b, 0);
  let u = random() * nucleus;
  for (let i = 0; i < kept; i++) { u -= weights[i]; if (u < 0) return ids[i]; }
  return ids[kept - 1];
}

/** Session options for a provider: on WebGPU the cache outputs stay on the GPU, since copying them back each token is the cost. */
export function sessionOptions(spec, provider) {
  if (provider !== 'webgpu') return {};
  const kv = Object.fromEntries([...spec.presentKeys, ...spec.presentValues].map((name) => [name, 'gpu-buffer']));
  return { preferredOutputLocation: kv };
}

function int64(ort, values, dims) {
  return new ort.Tensor('int64', BigInt64Array.from(values, (v) => BigInt(v)), dims);
}

function earliestStop(text, stops) {
  const at = stops.map((stop) => text.indexOf(stop)).filter((i) => i >= 0);
  return at.length ? Math.min(...at) : -1;
}

/** The prompt in one run, then one token per run, each run's present cache fed back as the next past; greedy at temperature 0, else seeded sampling.
 * `guide(schemaJson)` compiles a schema to a constraint whose `mask()` gives the allowed ids before each draw and whose `commit(id)` takes the drawn one. */
export async function generate({ ort, session, spec, promptIds, options = {}, onToken = () => {}, decode = null, signal = null,
  now = () => performance.now(), random = null, guide = null }) {
  checkRequest(spec, promptIds, options, { decode, guide });
  const constraint = constraintFor(guide, options.json_schema);
  try {
    return await decodeLoop({ ort, session, spec, promptIds, options, onToken, decode, signal, now, random, constraint });
  } finally {
    // A wasm-bindgen constraint holds wasm memory until it is freed.
    if (constraint && typeof constraint.free === 'function') constraint.free();
  }
}

async function decodeLoop({ ort, session, spec, promptIds, options, onToken, decode, signal, now, random, constraint }) {
  const sampling = { ...DEFAULTS, ...Object.fromEntries(['temperature', 'top_p', 'top_k'].filter((k) => options[k] !== undefined).map((k) => [k, options[k]])) };
  const draw = random ?? seededRandom(options.seed ?? Math.floor(Math.random() * SEED_MAX));
  const stopIds = new Set([...spec.eos, ...(options.stop_token_ids ?? [])]);
  const stops = options.stop ?? [];
  const started = now();
  const wantsPositions = session.inputNames.includes(spec.positionIds);
  const empty = () => new ort.Tensor('float32', new Float32Array(0), [1, spec.kvHeads, 0, spec.headSize]);
  let past = [...spec.pastKeys.map(empty), ...spec.pastValues.map(empty)];
  const pastNames = [...spec.pastKeys, ...spec.pastValues];
  const presentNames = [...spec.presentKeys, ...spec.presentValues];
  let step = promptIds;
  let total = 0;
  let runMs = 0;
  const ids = [];
  let text = null;
  let firstTokenMs = null;
  let finish = 'length';
  const deadline = options.max_millis ?? Infinity;
  while (ids.length < options.max_new_tokens) {
    if (signal && signal.aborted) { finish = 'cancelled'; break; }
    // An agent's time budget, as GenAI ends it: after the current token, with length.
    if (now() - started >= deadline) break;
    const feeds = { [spec.inputIds]: int64(ort, step, [1, step.length]), [spec.attentionMask]: int64(ort, new Array(total + step.length).fill(1), [1, total + step.length]) };
    if (wantsPositions) feeds[spec.positionIds] = int64(ort, step.map((_, i) => total + i), [1, step.length]);
    pastNames.forEach((name, i) => { feeds[name] = past[i]; });
    const ran = now();
    const out = await session.run(feeds);
    runMs += now() - ran;
    total += step.length;
    // A GPU-held past is freed once its successor exists; a CPU one is left to the garbage collector.
    for (const old of past) if (old.location === 'gpu-buffer' && typeof old.dispose === 'function') old.dispose();
    past = presentNames.map((name) => out[name]);
    const row = lastRow(out[spec.logits]);
    const next = sampleToken(constraint ? maskRow(row, constraint.mask()) : row, sampling, draw);
    if (constraint) constraint.commit(next);
    ids.push(next);
    if (firstTokenMs === null) firstTokenMs = now() - started;
    onToken(next);
    if (stopIds.has(next)) { finish = 'stop'; break; }
    if (stops.length) {
      text = decode(ids);
      const at = earliestStop(text, stops);
      if (at >= 0) { text = text.slice(0, at); finish = 'stop'; break; }
    }
    step = [next];
  }
  for (const old of past) if (old.location === 'gpu-buffer' && typeof old.dispose === 'function') old.dispose();
  if (typeof decode === 'function' && text === null) text = decode(ids);
  const decodeMs = now() - started - (firstTokenMs ?? 0);
  return { ids, text, finish_reason: finish, prompt_tokens: promptIds.length, completion_tokens: ids.length, time_to_first_token_ms: firstTokenMs,
    decode_tokens_per_s: ids.length > 1 && decodeMs > 0 ? ((ids.length - 1) * 1000) / decodeMs : null, run_ms: runMs };
}
