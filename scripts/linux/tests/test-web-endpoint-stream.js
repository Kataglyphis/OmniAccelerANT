#!/usr/bin/env node
// test-web-endpoint-stream.js: the web endpoint reader in Chrome over a cross-origin fake OpenAI server (CORS): words arrive as the body streams, and a stop ends it. See docs/source/browser-port.md#tests
'use strict';

const fs = require('node:fs');
const http = require('node:http');
const path = require('node:path');

const root = path.join(__dirname, '..', '..', '..');
const hub = path.join(root, 'third_party', 'ANTfrastructure', 'linux', 'scripts');
const { findChrome, launch, sleep } = require(path.join(hub, 'check-docs-sidebars.js'));

const WORDS = Array.from({ length: 30 }, (_, i) => `w${i} `);
const GAP_MS = 120;

// Origin B: the fake OpenAI server. It streams one word per GAP_MS, with CORS for origin A.
function fakeEndpoint(seen) {
  return http.createServer((request, response) => {
    response.setHeader('Access-Control-Allow-Origin', '*');
    response.setHeader('Access-Control-Allow-Headers', 'Content-Type, Authorization');
    response.setHeader('Access-Control-Allow-Methods', 'POST, OPTIONS');
    if (request.method === 'OPTIONS') { response.writeHead(204).end(); return; }
    if (request.method !== 'POST' || request.url !== '/v1/chat/completions') { response.writeHead(404).end(); return; }
    request.resume();
    const record = { sent: 0, closed: false };
    seen.push(record);
    // The response's close is the client leaving; the request's close fires once its body is read.
    response.on('close', () => { record.closed = true; });
    response.writeHead(200, { 'Content-Type': 'text/event-stream' });
    let index = 0;
    const timer = setInterval(() => {
      if (index < WORDS.length) {
        record.sent += 1;
        const chunk = { choices: [{ index: 0, delta: { content: WORDS[index] }, finish_reason: null }] };
        response.write(`data: ${JSON.stringify(chunk)}\n\n`);
        index += 1;
        return;
      }
      clearInterval(timer);
      response.write('data: {"choices":[{"index":0,"delta":{},"finish_reason":"stop"}]}\n\n');
      response.end('data: [DONE]\n\n');
    }, GAP_MS);
    response.on('close', () => clearInterval(timer));
  });
}

// Origin A: the page, and the app's web/javascript modules it imports.
function appServer() {
  const javascript = path.join(root, 'web', 'javascript');
  return http.createServer((request, response) => {
    if (request.url === '/' || request.url === '/index.html') {
      response.writeHead(200, { 'Content-Type': 'text/html' }).end('<!doctype html><meta charset="utf-8"><title>endpoint stream</title>');
      return;
    }
    const file = path.join(javascript, path.basename(request.url.split('?')[0]));
    if (request.url.startsWith('/js/') && fs.existsSync(file)) {
      response.writeHead(200, { 'Content-Type': 'text/javascript' }).end(fs.readFileSync(file));
      return;
    }
    response.writeHead(404).end();
  });
}

// Runs in the page: the reader, read as it streams, then stopped after its fifth word.
function scenario(urlB) {
  const steps = [];
  const bounded = (promise, name) => Promise.race([promise, new Promise((_, reject) => setTimeout(() => reject(new Error(`${name} did not finish in 20 s; steps ${steps.join(' > ')}`)), 20000))]);
  return (async () => {
    steps.push('import');
    const { generate } = await import('/js/endpoint-generate.mjs');
    steps.push('imported');
    const messages = [{ role: 'user', content: 'count' }];
    const started = performance.now();
    const full = { times: [], text: '' };
    const done = await bounded(generate({ endpoint: { url: urlB, model: 'fake' }, messages, options: { max_new_tokens: 64, temperature: 0 },
      onText: (text) => { full.times.push(performance.now() - started); full.text += text; } }), 'the whole answer');
    steps.push('whole');
    const stopAt = 5;
    const controller = new AbortController();
    const stopped = { times: [], text: '', afterStop: 0, aborted: false };
    const stopStart = performance.now();
    steps.push('stop-start');
    const cut = await bounded(generate({ endpoint: { url: urlB, model: 'fake' }, messages, options: { max_new_tokens: 64, temperature: 0 }, signal: controller.signal,
      onText: (text) => {
        if (stopped.aborted) { stopped.afterStop += 1; return; }
        stopped.times.push(performance.now() - stopStart); stopped.text += text;
        if (stopped.times.length === stopAt) { stopped.aborted = true; controller.abort(); }
      } }), 'the stopped answer');
    steps.push('stopped');
    return { full: { ...full, finish: done.finish_reason, pieces: full.times.length }, steps,
      stopped: { ...stopped, finish: cut.finish_reason, pieces: stopped.times.length, durationMs: performance.now() - stopStart } };
  })();
}

async function main() {
  const chrome = findChrome();
  if (!chrome) { process.stderr.write('test-web-endpoint-stream: no Chrome\n'); process.exit(2); }
  const seen = [];
  const endpoint = fakeEndpoint(seen);
  const app = appServer();
  await new Promise((resolve) => endpoint.listen(0, '127.0.0.1', resolve));
  await new Promise((resolve) => app.listen(0, '127.0.0.1', resolve));
  const urlA = `http://127.0.0.1:${app.address().port}`;
  const urlB = `http://127.0.0.1:${endpoint.address().port}`;
  let browser;
  let result;
  try {
    browser = await launch(chrome, ['--disable-gpu'], () => {});
    await browser.send('Page.navigate', { url: `${urlA}/` });
    for (let i = 0; i < 300 && !browser.loaded.length; i++) await sleep(100);
    const reply = await browser.send('Runtime.evaluate', { expression: `(${scenario})(${JSON.stringify(urlB)})`,
      awaitPromise: true, returnByValue: true }, 120000);
    result = (reply.result && reply.result.result && reply.result.result.value) || { error: JSON.stringify(reply.result || reply.error) };
  } finally {
    try { if (browser) await browser.close(); } finally { endpoint.close(); app.close(); }
  }
  if (result.error || !result.full) { process.stderr.write(`FAIL: ${result.error || JSON.stringify(result).slice(0, 600)}\n`); process.exit(1); }
  const { full, stopped } = result;
  const bad = [];
  if (full.pieces < 25) bad.push(`only ${full.pieces} words arrived`);
  if (full.finish !== 'stop') bad.push(`the whole answer finished as ${full.finish}`);
  const spread = full.times[full.times.length - 1] - full.times[0];
  if (spread < 2000) bad.push(`the words arrived in ${Math.round(spread)} ms, not as the body streams`);
  if (full.times[0] > spread / 2) bad.push('the first word came late, after most of the stream');
  if (stopped.finish !== 'cancelled') bad.push(`the stopped answer finished as ${stopped.finish}`);
  if (stopped.afterStop !== 0) bad.push(`${stopped.afterStop} words arrived after the stop`);
  if (stopped.pieces !== 5) bad.push(`the stop came after ${stopped.pieces} words, not 5`);
  if (!seen.length || !seen[seen.length - 1].closed) bad.push('the stopped request was not closed on the server');
  if (bad.length) { process.stderr.write(`FAIL: ${bad.join('; ')}\n`); process.exit(1); }
  console.log(`OK: ${full.pieces} words streamed over ${Math.round(spread)} ms cross-origin (first at ${Math.round(full.times[0])} ms); a stop after 5 words ended it as cancelled and closed the request`);
}

main().catch((error) => { process.stderr.write(`test-web-endpoint-stream: ${error.stack || error}\n`); process.exit(2); });
