#!/usr/bin/env node
// web-text-worker.js <app dir> <out.json> [--gpu] [--agent] [--model NAME [--tool-city CITY]] [--quota BYTES] [--firefox]: the app's inference worker chats in headless Chrome, or in Firefox: with --agent first an agent run on a fake endpoint before any model loads, then plan, load, a streamed round, cancel, a schema answered under llguidance, a round with a tool, agent runs and a cached reload. See docs/source/browser-port.md#tests
'use strict';

const fs = require('node:fs');
const path = require('node:path');

const hub = path.join(__dirname, '..', '..', '..', 'third_party', 'ANTfrastructure', 'linux', 'scripts');
const { findChrome, launch, sleep } = require(path.join(hub, 'check-docs-sidebars.js'));
const { WEBGPU_FLAGS } = require(path.join(hub, 'webgpu-canvas-readback.js'));
const { serveRoutes, within, consoleLine, ISOLATION } = require(path.join(hub, 'ort-web-detector-parity.js'));
const { runInFirefox } = require(path.join(__dirname, 'web-firefox.js'));

// Runs in the page: the app's own worker, as the playground's text engine speaks to it.
function chat(o) {
  // TP-W8.4: estimate() stubbed to a small quota, since this Chrome's estimate() ignores CDP's Storage.overrideQuotaForOrigin.
  const blob = (text) => URL.createObjectURL(new Blob([text], { type: 'text/javascript' }));
  const quotaShim = o.quota && blob(`import ${JSON.stringify(blob(`StorageManager.prototype.estimate = async () => ({ quota: ${o.quota}, usage: 0 });`))};
import ${JSON.stringify(o.worker)};`);
  const worker = new Worker(quotaShim || o.worker, { type: 'module' });
  let next = 0;
  const listeners = new Map();
  worker.onmessage = (m) => { const r = JSON.parse(m.data); const l = listeners.get(r.id); if (l) l(r); };
  const ask = (step, onPart = () => {}) => new Promise((resolve) => {
    const id = ++next;
    const parts = [];
    listeners.set(id, (r) => {
      if (r.done === false) { parts.push(r); onPart(r, id); return; }
      listeners.delete(id);
      resolve({ ...r, parts });
    });
    worker.postMessage(JSON.stringify({ id, ...step }));
  });
  const marks = {};
  const mark = (name) => fetch(`/mark/${name}`).then(() => { marks[name] = true; });
  const messages = [{ role: 'user', content: o.prompt }];
  const greedy = { max_new_tokens: o.budget, temperature: 0 };
  // No name is the manifest's first text model, the playground's default.
  const model = o.model ? { model: o.model } : {};
  const object = (properties, required = []) => ({ type: 'object', properties, required, additionalProperties: false });
  const pick = { type: 'function', acts: true, function: { name: 'pick', description: 'Pick a number.', parameters: object({ n: { enum: [7] } }, ['n']) } };
  return (async () => {
    const out = {};
    // No model is loaded yet, so this run is the endpoint's: the page's fake server calls pick, then answers.
    if (o.agent) {
      const events = [];
      const r = await ask({ op: 'agent', messages, tools: [pick], endpoint: { url: `${location.origin}/endpoint`, model: 'fake-model' },
        options: { max_steps: 2, generation: { max_new_tokens: 16 } } }, (part, id) => {
        if (!part.event) return;
        events.push(part.event);
        if (part.event.kind === 'approval_needed') {
          worker.postMessage(JSON.stringify({ id: ++next, op: 'agentDecide', target: id, decision: 'approve', call_id: part.event.call_id }));
          worker.postMessage(JSON.stringify({ id: ++next, op: 'agentDecide', target: id, decision: 'result', call_id: part.event.call_id, ok: true, content: '{"picked":7}' }));
        }
      });
      out.endpoint = { ...r, events };
    }
    out.plan = await ask({ op: 'planText', backend: o.backend, ...model });
    await mark('planned');
    out.load = await ask({ op: 'loadText', backend: o.backend, ...model });
    // TP-W8.4: under a small quota the load is the case; nothing after it runs.
    if (o.quota) { worker.terminate(); return out; }
    out.round = await ask({ op: 'generate', messages, options: greedy });
    out.second = await ask({ op: 'generate', messages: [...messages, { role: 'assistant', content: out.round.parts.map((p) => p.text).join('') },
      { role: 'user', content: o.prompt }], options: { ...greedy, max_new_tokens: 2 } });
    out.cancel = await ask({ op: 'generate', messages, options: { max_new_tokens: o.budget * 8, temperature: 0 } }, (part, id) => {
      if (part.token !== null && !out.cancelSent) { out.cancelSent = true; worker.postMessage(JSON.stringify({ id: 9999, op: 'cancel', target: id })); }
    });
    // The hub tiny model's schema case: one legal answer, which only a live grammar mask produces.
    out.schema = await ask({ op: 'generate', messages, options: { ...greedy, max_new_tokens: 8, json_schema: '{"enum":[7]}' } });
    // The agent loop over the tiny model's forced calls: an approved act, a denied one, and a read tool the worker answers.
    if (o.agent) {
      const status = { type: 'function', acts: false, function: { name: 'webcam_status', description: 'Whether the webcam runs.', parameters: object({}) } };
      const run = async (tools, choice, decide) => {
        const events = [];
        const r = await ask({ op: 'agent', messages, tools, options: { max_steps: 1, generation: { max_new_tokens: 48, tool_choice: choice } } }, (part, id) => {
          if (!part.event) return;
          events.push(part.event);
          if (part.event.kind === 'approval_needed') decide(id, part.event.call_id);
        });
        return { ...r, events };
      };
      const tell = (step) => worker.postMessage(JSON.stringify({ id: ++next, op: 'agentDecide', ...step }));
      out.approved = await run([pick], 'required', (target, callId) => {
        tell({ target, decision: 'approve', call_id: callId });
        tell({ target, decision: 'result', call_id: callId, ok: true, content: '{"picked":7}' });
      });
      out.denied = await run([pick], 'required', (target, callId) => tell({ target, decision: 'deny', call_id: callId, reason: 'not now' }));
      out.read = await run([status], { type: 'function', function: { name: 'webcam_status' } }, () => {});
    }
    // Checked by its call, never by token ids: ORT Web's wasm parts from native at token 85 (test-web-text-generation.sh).
    if (o.toolCity) {
      const tools = [{ type: 'function', function: { name: 'get_weather', description: 'Get the current weather in a city.',
        parameters: { type: 'object', properties: { city: { type: 'string', description: "The city's name" } }, required: ['city'] } } }];
      out.tool = await ask({ op: 'generate', messages: [{ role: 'user', content: `What is the weather in ${o.toolCity} right now?` }], tools,
        options: { max_new_tokens: 256, temperature: 0 } });
    }
    worker.terminate();
    // A new worker, as on a later visit: every file comes from Cache Storage.
    await mark('reloading');
    const again = new Worker(o.worker, { type: 'module' });
    out.reload = await new Promise((resolve) => {
      again.onmessage = (m) => { const r = JSON.parse(m.data); if (r.done !== false) resolve(r); };
      again.postMessage(JSON.stringify({ id: 1, op: 'loadText', backend: o.backend, ...model }));
    });
    again.terminate();
    return out;
  })();
}

async function main() {
  const [app, outFile, ...flags] = process.argv.slice(2);
  if (!app || !outFile) { process.stderr.write('usage: web-text-worker.js <app dir> <out.json> [--gpu] [--backend B] [--prompt P] [--budget N] [--agent] [--model NAME] [--tool-city CITY] [--quota BYTES] [--firefox]\n'); process.exit(2); }
  const flag = (name, fallback) => { const i = flags.indexOf(name); return i >= 0 ? flags[i + 1] : fallback; };
  const firefox = flags.includes('--firefox');
  const chrome = firefox ? '' : findChrome();
  if (!firefox && !chrome) { process.stderr.write('web-text-worker: no Chrome\n'); process.exit(2); }
  // Every request in order, so the report shows that no model file was asked for before loadText.
  const requests = [];
  // A fake OpenAI server, streamed as one: its first turn calls pick, every later one answers in words.
  const sse = (...chunks) => `${chunks.map((c) => `data: ${JSON.stringify(c)}

`).join('')}data: [DONE]

`;
  const endpointTurns = [
    sse({ choices: [{ delta: { tool_calls: [{ index: 0, id: 'e1', function: { name: 'pick', arguments: '{"n":7}' } }] } }] },
      { choices: [{ delta: {}, finish_reason: 'tool_calls' }], usage: { prompt_tokens: 30, completion_tokens: 9 } }),
    sse({ choices: [{ delta: { content: 'Seven' } }] }, { choices: [{ delta: { content: '.' }, finish_reason: 'stop' }] }),
  ];
  let endpointCalls = 0;
  const server = await serveRoutes((pathname) => {
    requests.push(pathname);
    if (pathname === '/') return { body: '<!doctype html><meta charset="utf-8"><title>web text worker</title>', type: 'text/html' };
    if (pathname.startsWith('/mark/')) return { body: 'ok', type: 'text/plain' };
    if (pathname === '/endpoint/v1/chat/completions') return { body: endpointTurns[Math.min(endpointCalls++, 1)], type: 'text/event-stream' };
    const file = within(app, pathname.slice(1));
    return file && fs.existsSync(file) ? { file } : null;
  }, ISOLATION);
  const origin = `http://127.0.0.1:${server.address().port}`;
  const logs = [];
  const args = { worker: `${origin}/inference/inference_worker.mjs`, backend: flag('--backend', 'auto'), prompt: flag('--prompt', 'abc'),
    budget: Number(flag('--budget', '4')), model: flag('--model', ''), toolCity: flag('--tool-city', ''),
    agent: flags.includes('--agent'), quota: Number(flag('--quota', '0')) };
  const expression = `(${chat})(${JSON.stringify(args)})`;
  let browser;
  let answer;
  try {
    if (firefox) {
      answer = await runInFirefox(server, expression, { headers: ISOLATION });
      fs.writeFileSync(outFile, `${JSON.stringify({ ...answer, requests, logs }, null, 1)}\n`);
      return;
    }
    browser = await launch(chrome, flags.includes('--gpu') ? WEBGPU_FLAGS : ['--disable-gpu'], (m) => {
      if (m.method === 'Runtime.consoleAPICalled') logs.push(consoleLine(m.params));
    });
    await browser.send('Page.navigate', { url: `${origin}/` });
    for (let i = 0; i < 300 && !browser.loaded.length; i++) await sleep(100);
    const reply = await browser.send('Runtime.evaluate', { expression, awaitPromise: true, returnByValue: true }, 1800000);
    answer = (reply.result && reply.result.result && reply.result.result.value) || { error: JSON.stringify(reply.result || reply.error) };
  } finally {
    try { if (browser) await browser.close(); } finally { server.closeAllConnections(); server.close(); }
  }
  fs.writeFileSync(outFile, `${JSON.stringify({ ...answer, requests, logs }, null, 1)}\n`);
}

main().catch((e) => { process.stderr.write(`web-text-worker: ${e.stack || e}\n`); process.exit(2); });
