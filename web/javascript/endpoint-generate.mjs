// endpoint-generate.mjs: text generation over an OpenAI-compatible endpoint, with the contract of ort-web-generate.mjs: messages, tools and their calls, finish reasons, json_schema, max_millis and cancel. See the hub's docs-sites.md § Generating text over an endpoint

import { DEFAULTS, TextGenerationError, checkRequest } from './ort-web-generate.mjs';

export { TextGenerationError };

// A server's HTML error page is cut here, as OxidANT's endpoint.rs cuts it.
const ERROR_BODY_LIMIT = 2000;
// One streamed line may hold this many characters, so a server cannot grow the buffer without bound.
export const STREAM_LINE_LIMIT = 1 << 20;
// The cap on one whole request, the stream included, as natively.
const TIMEOUT_MILLIS = 300000;

function invalid(message) {
  return new TextGenerationError('invalid_options', message);
}

function isObject(value) {
  return value !== null && typeof value === 'object' && !Array.isArray(value);
}

/** The messages, tools and tool choice as the server reads them; a tool's `acts` flag is the family's consent bit and stays here. */
export function chatRequest({ messages, tools = [], tool_choice: choice = 'auto' }) {
  if (!Array.isArray(messages) || !messages.length || !messages.every(isObject)) throw invalid('the messages are no non-empty list of objects');
  const names = new Set();
  const wireTools = (tools ?? []).map((tool) => {
    const fn = isObject(tool) && isObject(tool.function) ? tool.function : {};
    if (!isObject(tool) || tool.type !== 'function' || typeof fn.name !== 'string' || !fn.name) throw invalid(`a tool is not a named function: ${JSON.stringify(tool)}`);
    if (names.has(fn.name)) throw invalid(`two tools are named ${fn.name}`);
    names.add(fn.name);
    const { acts, ...wire } = tool;
    return wire;
  });
  if (isObject(choice) && !names.has(choice.function && choice.function.name)) throw invalid(`tool_choice names ${JSON.stringify(choice)}, which the tools lack`);
  const asked = new Set();
  const wireMessages = messages.map((m) => {
    if (m.role === 'tool') {
      if (!asked.has(m.tool_call_id)) throw invalid(`a tool message answers ${m.tool_call_id}, no call before it`);
      return m;
    }
    if (!Array.isArray(m.tool_calls) || !m.tool_calls.length) return m;
    return { ...m, tool_calls: m.tool_calls.map((c) => { asked.add(c.id); return { id: c.id, type: 'function', function: { name: c.name, arguments: c.arguments } }; }) };
  });
  // No tools sends neither key: a server without tool support refuses one it does not know.
  return wireTools.length ? { messages: wireMessages, tools: wireTools, tool_choice: choice } : { messages: wireMessages };
}

/** The whole POST body: the endpoint's `requestExtra` first so the caller's keys win, sampling knobs only where the caller moved them. */
export function chatBody({ model, messages, tools, tool_choice, options = {}, stream = true, requestExtra = {} }) {
  // The server holds the tokens, the template, the stops and the grammar, so only the option checks apply here.
  checkRequest({ context: Infinity }, [0], options, { decode: String, guide: () => null });
  if (typeof model !== 'string' || !model) throw invalid('no model: name one for the endpoint');
  const body = { ...requestExtra, model, ...chatRequest({ messages, tools, tool_choice }), max_tokens: options.max_new_tokens,
    temperature: options.temperature ?? 0, stream };
  if (stream) body.stream_options = { include_usage: true };
  if (body.temperature > 0) {
    if (options.top_p !== undefined && options.top_p !== DEFAULTS.top_p) body.top_p = options.top_p;
    if (options.top_k !== undefined && options.top_k !== DEFAULTS.top_k) body.top_k = options.top_k;
  }
  if (options.seed !== undefined && options.seed !== null) body.seed = options.seed;
  if (options.stop && options.stop.length) body.stop = options.stop;
  if (options.json_schema !== undefined && options.json_schema !== null) {
    body.response_format = { type: 'json_schema', json_schema: { name: 'response', schema: JSON.parse(options.json_schema), strict: true } };
  }
  return body;
}

function failed(message) {
  return new TextGenerationError('generation_failed', message);
}

/** An error's words: the error or its `message` when either is a non-empty string, else its JSON (owner D8). */
function errorText(error) {
  if (typeof error === 'string' && error) return error;
  if (isObject(error) && typeof error.message === 'string' && error.message) return error.message;
  return JSON.stringify(error);
}

/** A usage count: a whole, non-negative number, 7.0 among them; anything else is missing. */
function count(value) {
  return typeof value === 'number' && Number.isInteger(value) && value >= 0 ? value : null;
}

function usageOf(usage) {
  const pair = isObject(usage) ? [count(usage.prompt_tokens), count(usage.completion_tokens)] : [null, null];
  return pair.every((n) => n !== null) ? pair : null;
}

function thinkingOf(part) {
  return [part.reasoning_content, part.reasoning].find((t) => typeof t === 'string' && t) ?? '';
}

/** One call per index; a call without a name fails, as the contract's reader does. */
function finishCalls(slots) {
  return [...slots.keys()].sort((a, b) => a - b).map((index) => {
    const slot = slots.get(index);
    if (!slot.name) throw failed(`tool call ${JSON.stringify(slot.id)} has no name`);
    return { id: slot.id, name: slot.name, arguments: slot.arguments };
  });
}

function chunkOf(text) {
  let value;
  try { value = JSON.parse(text); } catch (error) { throw failed(`an unreadable answer (${error.message}): ${text.slice(0, ERROR_BODY_LIMIT)}`); }
  if (!isObject(value)) throw failed(`an answer that is not an object: ${text.slice(0, ERROR_BODY_LIMIT)}`);
  if (value.error !== undefined && value.error !== null) throw failed(errorText(value.error));
  return value;
}

/** A whole, non-streamed answer: text, thinking, the raw finish reason, the usage and the calls. */
export function readAnswer(body) {
  const answer = chunkOf(body);
  const choice = (answer.choices || [])[0] || {};
  const message = choice.message || {};
  const slots = new Map((message.tool_calls || []).map((c, i) => [i, { id: c.id, name: c.function && c.function.name, arguments: (c.function && c.function.arguments) ?? '' }]));
  return { text: message.content || '', thinking: thinkingOf(message), finish: choice.finish_reason ?? null, usage: usageOf(answer.usage), tool_calls: finishCalls(slots) };
}

/** A streamed answer, line by line: `push` gives the line's text and thinking pieces; `result()` what the stream said. */
export class StreamReader {
  constructor() {
    Object.assign(this, { text: '', thinking: '', finish: null, usage: null, done: false, slots: new Map() });
  }

  push(line) {
    const pieces = { text: '', thinking: '' };
    if (this.done) return pieces;
    if (line.length > STREAM_LINE_LIMIT) throw new TextGenerationError('stream_line_too_long', `a stream line is longer than ${STREAM_LINE_LIMIT} characters`);
    if (line.startsWith('error:')) throw failed(line.slice(6).trim());
    if (!line.startsWith('data:')) return pieces;
    const data = line.slice(5).trim();
    if (data === '[DONE]') { this.done = true; return pieces; }
    const chunk = chunkOf(data);
    const choice = (chunk.choices || [])[0];
    if (choice) {
      const delta = choice.delta || {};
      pieces.thinking = thinkingOf(delta);
      pieces.text = typeof delta.content === 'string' ? delta.content : '';
      (delta.tool_calls || []).forEach((part, position) => {
        const index = Number.isInteger(part.index) ? part.index : position;
        const slot = this.slots.get(index) ?? { id: null, name: null, arguments: '' };
        const fn = part.function || {};
        slot.id = part.id ?? slot.id;
        slot.name = fn.name ?? slot.name;
        slot.arguments += fn.arguments ?? '';
        this.slots.set(index, slot);
      });
      if (typeof choice.finish_reason === 'string') this.finish = choice.finish_reason;
    }
    this.usage = usageOf(chunk.usage) ?? this.usage;
    this.text += pieces.text;
    this.thinking += pieces.thinking;
    return pieces;
  }

  result() {
    return { text: this.text, thinking: this.thinking, finish: this.finish, usage: this.usage, done: this.done, tool_calls: finishCalls(this.slots) };
  }
}

/** The text contract's reason for a raw one: `length` and `tool_calls` are theirs, any other ends as `stop`. */
export function finishReason(raw) {
  return raw === 'length' || raw === 'tool_calls' ? raw : 'stop';
}

async function* linesOf(body) {
  const reader = body.getReader();
  const decoder = new TextDecoder();
  // A line's pieces from earlier reads; each read is searched alone, so a long line costs no rescans.
  const parts = [];
  let size = 0;
  try {
    for (;;) {
      const { value, done } = await reader.read();
      const chunk = done ? decoder.decode() : decoder.decode(value, { stream: true });
      let from = 0;
      let at;
      while ((at = chunk.indexOf('\n', from)) >= 0) {
        parts.push(chunk.slice(from, at));
        // A CRLF's \r goes with the trim in StreamReader.push.
        yield parts.join('');
        parts.length = 0;
        size = 0;
        from = at + 1;
      }
      const rest = chunk.slice(from);
      if (rest) { parts.push(rest); size += rest.length; }
      // An overlong line goes to the reader whole, which refuses it before the buffer grows further.
      if (done || size > STREAM_LINE_LIMIT) { if (size) yield parts.join(''); return; }
    }
  } finally {
    reader.releaseLock();
  }
}

/** One answer from the endpoint. `endpoint` is `{ url, model, apiKey, headers, requestExtra, timeoutMillis }`, `url` without `/v1`.
 * Text streams to `onText`, thinking to `onThinking`; an aborted `signal` ends it with `cancelled`, `max_millis` with `length`. */
export async function generate({ endpoint, messages, tools = [], tool_choice = 'auto', options = {}, onText = () => {}, onThinking = () => {},
  signal = null, stream = true, fetch: fetchImpl = globalThis.fetch, now = () => performance.now() }) {
  const { url, model, apiKey = null, headers = {}, requestExtra = {}, timeoutMillis = TIMEOUT_MILLIS } = endpoint || {};
  if (messages === undefined) throw invalid('the endpoint takes messages, not prompt ids: its server holds the template');
  if (typeof url !== 'string' || !/^https?:\/\//.test(url)) throw invalid(`the endpoint URL ${JSON.stringify(url)} is no http(s) URL`);
  const body = chatBody({ model, messages, tools, tool_choice, options, stream, requestExtra });
  const started = now();
  const abort = new AbortController();
  let cut = null;
  const end = (reason) => { if (!cut) { cut = reason; abort.abort(); } };
  const onAbort = () => end('cancelled');
  if (signal) { if (signal.aborted) onAbort(); else signal.addEventListener('abort', onAbort); }
  const budget = options.max_millis ?? Infinity;
  const timers = [setTimeout(() => end('timeout'), timeoutMillis)];
  if (Number.isFinite(budget)) timers.push(setTimeout(() => end('length'), budget));
  const reader = new StreamReader();
  let first = null;
  let pieces = 0;
  const piece = ({ text, thinking }) => {
    if (!text && !thinking) return;
    pieces += 1;
    if (first === null) first = now();
    if (thinking) onThinking(thinking);
    if (text) onText(text);
  };
  let read = null;
  try {
    const response = await fetchImpl(`${url.replace(/\/+$/, '')}/v1/chat/completions`, { method: 'POST', signal: abort.signal, body: JSON.stringify(body),
      headers: { 'Content-Type': 'application/json', ...headers, ...(apiKey ? { Authorization: `Bearer ${apiKey}` } : {}) } });
    if (!response.ok) {
      const error = new TextGenerationError('endpoint_status', `HTTP ${response.status}: ${(await response.text()).slice(0, ERROR_BODY_LIMIT)}`);
      error.status = response.status;
      throw error;
    }
    if (stream) {
      for await (const line of linesOf(response.body)) {
        piece(reader.push(line));
        if (reader.done) break;
      }
      read = reader.result();
    } else {
      read = readAnswer(await response.text());
      piece(read);
    }
  } catch (error) {
    // A refused answer leaves nothing to read; without this the server goes on generating it.
    abort.abort();
    if (error instanceof TextGenerationError) throw error;
    if (cut === 'timeout') throw new TextGenerationError('endpoint_timed_out', `${url}: no whole answer in ${timeoutMillis} ms`);
    if (!cut) throw new TextGenerationError('endpoint_unreachable', `${url}: ${(error && error.message) || error}`);
    read = reader.result();
  } finally {
    timers.forEach(clearTimeout);
    if (signal) signal.removeEventListener('abort', onAbort);
  }
  // A cancel always wins; the time budget ends an answer the server had not finished yet, after what arrived.
  let finish;
  if (cut === 'cancelled') finish = 'cancelled';
  else if (read.finish !== null) finish = finishReason(read.finish);
  else if (cut === 'length') finish = 'length';
  else throw failed('the stream ended without a finish reason');
  const [prompt, completion] = read.usage ?? [0, pieces];
  const decodeSeconds = first === null ? 0 : (now() - first) / 1000;
  return { ids: [], text: read.text, thinking: read.thinking, tool_calls: read.tool_calls, finish_reason: finish, raw_finish_reason: read.finish,
    prompt_tokens: prompt, completion_tokens: completion, time_to_first_token_ms: first === null ? null : first - started,
    decode_tokens_per_s: completion > 1 && decodeSeconds > 0 ? (completion - 1) / decodeSeconds : null, answered_by: 'endpoint', model };
}

/** A gen backend over one endpoint, for a loop that calls `gen.generate({ messages, tools, options, signal, onText })`. */
export function endpointGen(endpoint, { fetch: fetchImpl = globalThis.fetch, stream = true, now } = {}) {
  return { kind: 'endpoint', model: endpoint && endpoint.model,
    generate: (args) => generate({ ...args, endpoint, stream, fetch: fetchImpl, ...(now ? { now } : {}) }) };
}
