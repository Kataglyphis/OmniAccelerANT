// endpoint-generate.mjs: text generation over an OpenAI-compatible endpoint, with the contract of ort-web-generate.mjs: messages, tools and their calls, finish reasons, json_schema, max_millis and cancel. See the hub's docs-sites.md § Generating text over an endpoint

import { DEFAULTS, TextGenerationError, checkRequest } from './ort-web-generate.mjs';

export { TextGenerationError };

// A failure shows this much of what the server sent, as OxidANT's endpoint.rs does.
const SHOWN_LIMIT = 2000;
// One line may hold this many bytes, as natively, so a server cannot grow the buffer without bound.
export const STREAM_LINE_LIMIT = 1 << 20;
// How long the server may send nothing, before its first byte and between two.
const TIMEOUT_MILLIS = 300000;
// setTimeout runs a longer delay at once.
const TIMER_MAX = 2 ** 31 - 1;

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

function tooLong(message) {
  return new TextGenerationError('stream_line_too_long', message);
}

const UTF8 = new TextEncoder();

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

// A server's field of another type than the contract's reads as missing.
function choiceOf(answer) {
  const first = Array.isArray(answer.choices) ? answer.choices[0] : null;
  return isObject(first) ? first : null;
}

function textOf(part) {
  return typeof part.content === 'string' ? part.content : '';
}

function thinkingOf(part) {
  return [part.reasoning_content, part.reasoning].find((t) => typeof t === 'string' && t) ?? '';
}

function callsOf(part) {
  return Array.isArray(part.tool_calls) ? part.tool_calls.map((c) => (isObject(c) ? c : {})) : [];
}

/** The reason as the server sent it; an empty one is none. */
function reasonOf(choice) {
  return typeof choice.finish_reason === 'string' && choice.finish_reason ? choice.finish_reason : null;
}

/** One call per index; a call without a name fails, as the contract's reader does. */
function finishCalls(slots) {
  return [...slots.keys()].sort((a, b) => a - b).map((index) => {
    const slot = slots.get(index);
    if (!slot.name) throw failed(`tool call ${JSON.stringify(slot.id)} has no name`);
    return { id: slot.id, name: slot.name, arguments: slot.arguments };
  });
}

const NO_REPLY = "the endpoint's answer is no chat reply";

function shown(text) {
  return text.slice(0, SHOWN_LIMIT) || 'it is empty';
}

/** The JSON object in `text`; a text that holds none fails as `what`, an error inside it with the server's words. */
function objectIn(text, what) {
  let value;
  try { value = JSON.parse(text); } catch { value = null; }
  if (!isObject(value)) throw failed(`${what}: ${shown(text)}`);
  if (value.error !== undefined && value.error !== null) throw failed(errorText(value.error));
  return value;
}

/** A whole, non-streamed answer: text, thinking, the raw finish reason, the usage and the calls. */
export function readAnswer(body) {
  const text = body.trim();
  const answer = objectIn(text, NO_REPLY);
  const choice = choiceOf(answer);
  if (!choice) throw failed(`the endpoint's answer has no choices: ${shown(text)}`);
  const message = isObject(choice.message) ? choice.message : {};
  const slots = new Map(callsOf(message).map((c, i) => [i, { id: c.id, name: c.function && c.function.name, arguments: (c.function && c.function.arguments) ?? '' }]));
  return { text: textOf(message), thinking: thinkingOf(message), finish: reasonOf(choice), usage: usageOf(answer.usage), tool_calls: finishCalls(slots) };
}

/** A streamed answer, line by line: `push` gives the line's text and thinking pieces; `result()` what the stream said. */
export class StreamReader {
  constructor() {
    Object.assign(this, { text: '', thinking: '', finish: null, usage: null, done: false, slots: new Map(), streamed: false, body: '', held: 0 });
  }

  push(line) {
    const pieces = { text: '', thinking: '' };
    if (this.done) return pieces;
    if (line.startsWith('error:')) throw failed(line.slice(6).trim());
    if (!line.startsWith('data:')) {
      if (this.streamed) return pieces;
      this.body += `${line}\n`;
      this.held += UTF8.encode(line).length + 1;
      // Held like one line, so it has the limit of one; its last line end is no part of it.
      if (this.held - 1 > STREAM_LINE_LIMIT) throw tooLong('the endpoint sent an answer over 1 MiB that is no stream, and this client holds no more');
      return pieces;
    }
    this.streamed = true;
    this.body = '';
    const data = line.slice(5).trim();
    if (data === '[DONE]') { this.done = true; return pieces; }
    const chunk = objectIn(data, 'an unreadable stream chunk');
    const choice = choiceOf(chunk);
    if (choice) {
      const delta = isObject(choice.delta) ? choice.delta : {};
      pieces.thinking = thinkingOf(delta);
      pieces.text = textOf(delta);
      callsOf(delta).forEach((part, position) => {
        const index = Number.isInteger(part.index) ? part.index : position;
        const slot = this.slots.get(index) ?? { id: null, name: null, arguments: '' };
        const fn = part.function || {};
        slot.id = part.id ?? slot.id;
        slot.name = fn.name ?? slot.name;
        slot.arguments += fn.arguments ?? '';
        this.slots.set(index, slot);
      });
      this.finish = reasonOf(choice) ?? this.finish;
    }
    this.usage = usageOf(chunk.usage) ?? this.usage;
    this.text += pieces.text;
    this.thinking += pieces.thinking;
    return pieces;
  }

  result() {
    return { text: this.text, thinking: this.thinking, finish: this.finish, usage: this.usage, done: this.done, tool_calls: finishCalls(this.slots) };
  }

  /** A body without one stream line, read as a whole answer: some servers ignore `stream: true`. Null after a stream. */
  whole() {
    return this.streamed ? null : readAnswer(this.body);
  }
}

/** The text contract's reason for a raw one: `length` and `tool_calls` are theirs, any other ends as `stop`. */
export function finishReason(raw) {
  return raw === 'length' || raw === 'tool_calls' ? raw : 'stop';
}

/** The body's bytes as they arrive, `heard` called for each read; a response without a stream gives its text at once. */
async function* chunksOf(response, heard) {
  if (!response.body) { yield UTF8.encode(await response.text()); return; }
  const reader = response.body.getReader();
  try {
    for (;;) {
      const { value, done } = await reader.read();
      if (done) return;
      heard();
      yield value;
    }
  } finally {
    reader.releaseLock();
  }
}

/** The start of an error body, which is the server's reason. */
async function startOf(chunks) {
  const decoder = new TextDecoder();
  let text = '';
  let left = SHOWN_LIMIT;
  for await (const chunk of chunks) {
    text += decoder.decode(chunk.subarray(0, left), { stream: true });
    left -= chunk.length;
    if (left <= 0) break;
  }
  return (text + decoder.decode()).trim();
}

/** The body's lines, cut as bytes: the limit counts what the server sent, and a character split over two reads stays whole. */
async function* linesOf(chunks) {
  const decoder = new TextDecoder();
  // A line's bytes from earlier reads; each read is searched alone, so a long line costs no rescans.
  const parts = [];
  let size = 0;
  let last = 0;
  // A CRLF's \r goes with the trim in StreamReader.push.
  const line = () => { size = 0; return parts.splice(0).map((part) => decoder.decode(part, { stream: true })).join('') + decoder.decode(); };
  for await (const chunk of chunks) {
    for (let from = 0, at = 0; at >= 0; from = at + 1) {
      at = chunk.indexOf(10, from);
      const rest = chunk.subarray(from, at < 0 ? chunk.length : at);
      if (rest.length) { parts.push(rest); size += rest.length; last = rest[rest.length - 1]; }
      // As natively, the \r before a \n is no byte of its line.
      if (size - (last === 13 ? 1 : 0) > STREAM_LINE_LIMIT) throw tooLong('the endpoint sent a line over 1 MiB, the limit this client and the native one keep');
      if (at >= 0) yield line();
    }
  }
  if (size) yield line();
}

/** One answer from the endpoint. `endpoint` is `{ url, model, apiKey, headers, requestExtra, timeoutMillis }`, `url` without `/v1`.
 * Text streams to `onText`, thinking to `onThinking`; an aborted `signal` ends it with `cancelled`, `max_millis` with `length`.
 * `timeoutMillis` limits each silence of the server, not the request. */
export async function generate({ endpoint, messages, tools = [], tool_choice = 'auto', options = {}, onText = () => {}, onThinking = () => {},
  signal = null, stream = true, fetch: fetchImpl = globalThis.fetch, now = () => performance.now() }) {
  const { url, model, apiKey = null, headers = {}, requestExtra = {}, timeoutMillis = TIMEOUT_MILLIS } = endpoint || {};
  if (messages === undefined) throw invalid('the endpoint takes messages, not prompt ids: its server holds the template');
  if (typeof url !== 'string' || !/^https?:\/\//i.test(url)) throw invalid(`the endpoint URL ${JSON.stringify(url)} is no http(s) URL`);
  const body = chatBody({ model, messages, tools, tool_choice, options, stream, requestExtra });
  const started = now();
  const abort = new AbortController();
  let cut = null;
  const end = (reason) => { if (!cut) { cut = reason; abort.abort(); } };
  const onAbort = () => end('cancelled');
  if (signal) { if (signal.aborted) onAbort(); else signal.addEventListener('abort', onAbort); }
  const after = (millis, reason) => setTimeout(() => end(reason), Math.min(millis, TIMER_MAX));
  const budget = after(options.max_millis ?? Infinity, 'length');
  let silence;
  const heard = () => { clearTimeout(silence); silence = after(timeoutMillis, 'timeout'); };
  heard();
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
  let answered = false;
  let whole = null;
  let read = null;
  try {
    const response = await fetchImpl(`${url.replace(/\/+$/, '')}/v1/chat/completions`, { method: 'POST', signal: abort.signal, body: JSON.stringify(body),
      headers: { 'Content-Type': 'application/json', ...headers, ...(apiKey ? { Authorization: `Bearer ${apiKey}` } : {}) } });
    answered = true;
    heard();
    const chunks = chunksOf(response, heard);
    if (!response.ok) {
      const error = new TextGenerationError('endpoint_status', (await startOf(chunks)) || 'its body is empty');
      error.status = response.status;
      throw error;
    }
    for await (const line of linesOf(chunks)) {
      piece(reader.push(line));
      // A cancel from `onText` ends the answer after that piece, as natively.
      if (reader.done || cut) break;
    }
    if (!cut) whole = reader.whole();
    if (whole) piece(whole);
    read = whole ?? reader.result();
  } catch (error) {
    if (error instanceof TextGenerationError) throw error;
    if (cut === 'timeout') throw new TextGenerationError('endpoint_timed_out', `${url} sent nothing for ${timeoutMillis / 1000} s`);
    if (!cut) throw new TextGenerationError('endpoint_unreachable', `${url}${answered ? ' broke off its answer' : ''}: ${(error && error.message) || error}`);
    read = reader.result();
  } finally {
    // Else the server goes on with an answer nobody reads, or holds the connection of a finished one.
    abort.abort();
    clearTimeout(budget);
    clearTimeout(silence);
    if (signal) signal.removeEventListener('abort', onAbort);
  }
  // A cancel always wins; the time budget ends an answer the server had not finished yet, after what arrived.
  let finish;
  if (cut === 'cancelled') finish = 'cancelled';
  else if (read.finish !== null || whole) finish = finishReason(read.finish);
  else if (cut === 'length') finish = 'length';
  else throw failed('the stream ended without a finish reason');
  // A whole answer comes at once, so its arrival says nothing about its tokens or their rate.
  const [prompt, completion] = read.usage ?? [null, whole ? null : pieces];
  const decodeSeconds = whole || first === null ? 0 : (now() - first) / 1000;
  return { ids: [], text: read.text, thinking: read.thinking, tool_calls: read.tool_calls, finish_reason: finish, raw_finish_reason: read.finish,
    prompt_tokens: prompt, completion_tokens: completion, time_to_first_token_ms: first === null ? null : first - started,
    decode_tokens_per_s: completion > 1 && decodeSeconds > 0 ? (completion - 1) / decodeSeconds : null, answered_by: 'endpoint', model };
}

/** A gen backend over one endpoint, for a loop that calls `gen.generate({ messages, tools, options, signal, onText })`. */
export function endpointGen(endpoint, { fetch: fetchImpl = globalThis.fetch, stream = true, now } = {}) {
  return { kind: 'endpoint', model: endpoint && endpoint.model,
    generate: (args) => generate({ ...args, endpoint, stream, fetch: fetchImpl, ...(now ? { now } : {}) }) };
}
