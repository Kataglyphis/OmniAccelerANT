#!/usr/bin/env node
// test-web-endpoint-stream.js <app dir>: the Chat's endpoint through the built app's worker in Chrome, over a cross-origin fake OpenAI server (CORS): the loop's wasm comes with the first answer, words arrive as the body streams, thinking stays apart, an error keeps its name and a stop ends the answer, also while the wasm loads, and a wasm that never came is named. See docs/source/browser-port.md#tests
'use strict';

const fs = require('node:fs');
const http = require('node:http');
const path = require('node:path');

const hub = path.join(__dirname, '..', '..', '..', 'third_party', 'ANTfrastructure', 'linux', 'scripts');
const { findChrome, launch, sleep } = require(path.join(hub, 'check-docs-sidebars.js'));
const { serveRoutes, within, ISOLATION } = require(path.join(hub, 'ort-web-detector-parity.js'));

const WORDS = Array.from({ length: 30 }, (_, i) => `w${i} `);
const GAP_MS = 120;
const STOP_AT = 5;
// More than an agent run may spend, which must not limit a chat answer.
const LONG = 5000;
// The app twice more: one's wasm waits on the server until the page asks for `/mark/arrived`, the other's is missing.
const WASM = '/text/kataglyphis_text_web_bg.wasm';
const [HELD, GONE] = ['/held', '/gone'];

const chunk = (content, finish = null) => `data: ${JSON.stringify({ choices: [{ index: 0, delta: { content }, finish_reason: finish }] })}\n\n`;
const END = `${chunk('', 'stop')}data: {"choices":[],"usage":{"prompt_tokens":7,"completion_tokens":30}}\n\ndata: [DONE]\n\n`;

// Origin B's answers by the first part of the path; `words` streams one word per GAP_MS.
const ANSWERS = {
  words(response) {
    let index = 0;
    const timer = setInterval(() => {
      if (index < WORDS.length) { response.write(chunk(WORDS[index++])); return; }
      clearInterval(timer);
      response.end(END);
    }, GAP_MS);
    response.on('close', () => clearInterval(timer));
  },
  thinking(response) { response.end(`${chunk('<think>I add')}${chunk(' them.</think>\n\nFour.')}${END}`); },
  // A server that ignores `stream: true`.
  whole(response) { response.end(JSON.stringify({ choices: [{ message: { content: 'Four.' }, finish_reason: 'stop' }], usage: { prompt_tokens: 7, completion_tokens: 2 } })); },
  // A model that only thinks and calls a tool, which this chat never offered.
  call(response) {
    const delta = { reasoning_content: 'hm', tool_calls: [{ index: 0, id: 'c1', function: { name: 'pick', arguments: '{}' } }] };
    response.end(`data: ${JSON.stringify({ choices: [{ index: 0, delta, finish_reason: 'tool_calls' }] })}\n\ndata: {"choices":[],"usage":{"prompt_tokens":7,"completion_tokens":3}}\n\ndata: [DONE]\n\n`);
  },
};

// Origin B: the fake OpenAI server, with CORS for origin A; `seen` keeps each request's body and whether the client left.
function fakeEndpoint(seen) {
  return http.createServer((request, response) => {
    response.setHeader('Access-Control-Allow-Origin', '*');
    response.setHeader('Access-Control-Allow-Headers', 'Content-Type, Authorization');
    response.setHeader('Access-Control-Allow-Methods', 'POST, OPTIONS');
    if (request.method === 'OPTIONS') { response.writeHead(204).end(); return; }
    const [, name, route] = request.url.match(/^\/([a-z]+)(\/v1\/chat\/completions)$/) || [];
    if (request.method !== 'POST' || !route) { response.writeHead(404).end(); return; }
    const record = { name, body: '', closed: false };
    seen.push(record);
    request.on('data', (part) => { record.body += part; });
    // The response's close is the client leaving; the request's close fires once its body is read.
    response.on('close', () => { record.closed = true; });
    if (name === 'loading') { response.writeHead(503, { 'Content-Type': 'text/plain' }).end('the model is loading\n'); return; }
    response.writeHead(200, { 'Content-Type': 'text/event-stream' });
    ANSWERS[name](response);
  });
}

// Runs in the page: the app's own worker, as the playground's text engine speaks to it.
function scenario({ base, stopAt, long, held, gone }) {
  const client = (app) => {
    const worker = new Worker(`${app}/inference/inference_worker.mjs`, { type: 'module' });
    const listeners = new Map();
    let next = 0;
    worker.onmessage = (m) => { const r = JSON.parse(m.data); const l = listeners.get(r.id); if (l) l(r); };
    const ask = (step, onPart = () => {}) => new Promise((resolve, reject) => {
      const id = ++next;
      const started = performance.now();
      const times = [];
      const parts = [];
      worker.onerror = (e) => reject(new Error(e.message || 'the worker did not start'));
      setTimeout(() => reject(new Error(`${app}: ${step.op} ${JSON.stringify(step.endpoint)} did not finish in 20 s`)), 20000);
      listeners.set(id, (r) => {
        if (r.done !== false) { resolve({ ...r, parts, times }); return; }
        times.push(performance.now() - started);
        parts.push(r.event ?? r.text);
        onPart(id, parts.length);
      });
      worker.postMessage(JSON.stringify({ id, ...step }));
    });
    const answer = (name, onPart, max_new_tokens = 64, op = 'generate') => ask({ op, messages: [{ role: 'user', content: 'count' }], options: { max_new_tokens, temperature: 0 },
      endpoint: { url: `${base}/${name}`, model: 'fake' } }, onPart);
    const cancel = (target) => worker.postMessage(JSON.stringify({ id: 9999, op: 'cancel', target }));
    return { ask, answer, cancel };
  };
  return (async () => {
    const out = {};
    const { ask, answer, cancel } = client('');
    // Any step proves that the worker runs; this one needs no file of the build.
    out.ready = await ask({ op: 'cancel', target: 0 });
    await fetch('/mark/asked');
    out.full = await answer('words');
    // Without a loop the marks below would wait for a file that nobody asks for.
    if (!out.full.ok) return { error: `the first answer failed: ${JSON.stringify(out.full.error)}` };
    out.stopped = await answer('words', (id, parts) => { if (parts === stopAt) cancel(id); });
    out.thinking = await answer('thinking', undefined, long);
    out.loading = await answer('loading');
    out.whole = await answer('whole');
    out.call = await answer('call');
    const slow = client(held);
    const early = slow.answer('words');
    const agent = slow.answer('words', undefined, 64, 'agent');
    await Promise.race([fetch('/mark/held'), early]);
    slow.cancel(1);
    out.early = await early;
    slow.cancel(2);
    out.agent = await agent;
    await fetch('/mark/arrived');
    out.later = await slow.answer('thinking');
    out.missing = await client(gone).answer('words');
    return out;
  })().catch((e) => ({ error: String((e && e.message) || e) }));
}

function problems({ ready, full, stopped, thinking, loading, whole, call, early, agent, later, missing, closed }, requests, seen) {
  const bad = [];
  const check = (ok, what) => { if (!ok) bad.push(what); };
  const loop = (p) => p.startsWith('/text/');
  check(ready.ok && ready.cancelled === false, `the worker did not start: ${JSON.stringify(ready)}`);
  check(!requests.slice(0, requests.indexOf('/mark/asked')).some(loop), 'the loop was fetched before the first answer');
  check(requests.filter(loop).length === 3, `the loop's files were fetched as ${requests.filter(loop)}`);
  check(full.parts.join('') === WORDS.join(''), `the whole answer read ${JSON.stringify(full.parts.join(''))}, ${JSON.stringify(full.error)}`);
  check(full.stop_reason === 'stop' && full.prompt_tokens === 7 && full.completion_tokens === 30, `the whole answer ended as ${full.stop_reason} with ${full.prompt_tokens} and ${full.completion_tokens} tokens`);
  const spread = full.times.at(-1) - full.times[0];
  check(spread >= 2000, `the words arrived in ${Math.round(spread)} ms, not as the body streams`);
  check(full.times[0] <= spread / 2, 'the first word came late, after most of the stream');
  check(stopped.stop_reason === 'cancelled', `the stopped answer ended as ${stopped.stop_reason}`);
  check(stopped.parts.length >= STOP_AT && stopped.parts.length <= STOP_AT + 1, `the stop after ${STOP_AT} words left ${stopped.parts.length}`);
  check(closed[1], 'the stopped request was not closed on the server');
  check(thinking.parts.join('') === 'Four.' && thinking.thinking === 'I add them.', `a thinking model's answer read ${JSON.stringify([thinking.parts, thinking.thinking, thinking.error])}`);
  check(!loading.ok && loading.error.code === 'endpoint_status' && loading.error.message.includes('503: the model is loading'), `a server's error read ${JSON.stringify(loading.error)}`);
  check(JSON.parse(seen[2].body).max_tokens === LONG, `${LONG} tokens were asked for as ${JSON.parse(seen[2].body).max_tokens}`);
  check(whole.parts.join('') === 'Four.' && whole.stop_reason === 'stop', `a server that does not stream read ${JSON.stringify([whole.parts, whole.stop_reason, whole.error])}`);
  check(!call.ok && call.error.code === 'no_answer' && call.error.message.includes('it only thought (2 characters of thinking, 3 tokens)'), `a call alone read ${JSON.stringify([call.parts, call.stop_reason, call.error])}`);
  check(early.ok && early.stop_reason === 'cancelled' && !early.parts.length, `a stop before the wasm came read ${JSON.stringify([early.parts, early.stop_reason, early.error])}`);
  check(agent.ok && JSON.stringify(agent.parts) === '[{"kind":"done","finish":"cancelled"}]', `an agent run stopped there read ${JSON.stringify([agent.parts, agent.error])}`);
  check(later.parts.join('') === 'Four.', `the answer after it read ${JSON.stringify([later.parts, later.error])}`);
  check(!missing.ok && missing.error.code === 'part-missing' && missing.error.message.includes('404'), `a missing wasm read ${JSON.stringify([missing.parts, missing.error])}`);
  const asked = seen.map((s) => s.name).join(' ');
  check(asked === 'words words thinking loading whole call thinking', `the server was asked ${asked}: a stopped question must not reach it`);
  // A strict server refuses a key it does not know, such as a null tool_calls.
  const messages = seen.map((s) => JSON.stringify(JSON.parse(s.body).messages));
  check(messages.every((m) => m === '[{"role":"user","content":"count"}]'), `the server was sent ${messages}`);
  return { bad, spread };
}

async function main() {
  const [app] = process.argv.slice(2);
  if (!app) { process.stderr.write('usage: test-web-endpoint-stream.js <app dir>\n'); process.exit(2); }
  for (const need of ['inference/inference_worker.mjs', 'javascript/endpoint-generate.mjs', 'text/kataglyphis_text_web_bg.wasm']) {
    if (!fs.existsSync(path.join(app, need))) { process.stderr.write(`FAIL: ${app}/${need} is missing: build the app first (omni_web_app_build)\n`); process.exit(1); }
  }
  const chrome = findChrome();
  if (!chrome) { process.stderr.write('test-web-endpoint-stream: no Chrome\n'); process.exit(2); }
  const seen = [];
  const endpoint = fakeEndpoint(seen);
  await new Promise((resolve) => endpoint.listen(0, '127.0.0.1', resolve));
  // Origin A: the page and the built app's files, every request in order.
  const requests = [];
  const server = await serveRoutes((pathname) => {
    requests.push(pathname);
    if (pathname === '/') return { body: '<!doctype html><meta charset="utf-8"><title>endpoint stream</title>', type: 'text/html' };
    if (pathname.startsWith('/mark/')) return { body: 'ok', type: 'text/plain' };
    if (pathname === GONE + WASM) return null;
    const file = within(app, pathname.replace(HELD, '').replace(GONE, '').slice(1));
    return file && fs.existsSync(file) ? { file } : null;
  }, ISOLATION);
  // The hub's server answers at once, so what must wait does so before it: the wasm for `arrived`, `held` for the wasm's request.
  const signal = () => { let fire; const fired = new Promise((resolve) => { fire = resolve; }); return { fire, fired }; };
  const [wanted, arrived] = [signal(), signal()];
  const [serve] = server.listeners('request');
  server.removeAllListeners('request');
  server.on('request', async (request, response) => {
    if (request.url === HELD + WASM) { wanted.fire(); await arrived.fired; }
    if (request.url === '/mark/held') await wanted.fired;
    if (request.url === '/mark/arrived') arrived.fire();
    serve(request, response);
  });
  let browser;
  let result;
  try {
    browser = await launch(chrome, ['--disable-gpu'], () => {});
    await browser.send('Page.navigate', { url: `http://127.0.0.1:${server.address().port}/` });
    for (let i = 0; i < 300 && !browser.loaded.length; i++) await sleep(100);
    const args = { base: `http://127.0.0.1:${endpoint.address().port}`, stopAt: STOP_AT, long: LONG, held: HELD, gone: GONE };
    const reply = await browser.send('Runtime.evaluate', { expression: `(${scenario})(${JSON.stringify(args)})`, awaitPromise: true, returnByValue: true }, 120000);
    result = (reply.result && reply.result.result && reply.result.result.value) || { error: JSON.stringify(reply.result || reply.error) };
    // Read while the worker lives: its end, or the browser's, closes every request.
    result.closed = seen.map((s) => s.closed);
  } finally {
    try { if (browser) await browser.close(); } finally { endpoint.closeAllConnections(); endpoint.close(); server.closeAllConnections(); server.close(); }
  }
  if (result.error) { process.stderr.write(`FAIL: ${result.error.slice(0, 600)}\n`); process.exit(1); }
  const { bad, spread } = problems(result, requests, seen);
  if (bad.length) { process.stderr.write(`${bad.map((b) => `FAIL: ${b}`).join('\n')}\n`); process.exit(1); }
  console.log(`OK: ${result.full.parts.length} words streamed over ${Math.round(spread)} ms cross-origin through the worker (first at ${Math.round(result.full.times[0])} ms);`
    + ` a stop after ${STOP_AT} words left ${result.stopped.parts.length}, ended it as cancelled and closed the request, and one before the loop's wasm came sent nothing;`
    + ' thinking, a whole answer, a call alone, a 503 and a missing wasm read as they should');
}

main().catch((error) => { process.stderr.write(`test-web-endpoint-stream: ${error.stack || error}\n`); process.exit(2); });
