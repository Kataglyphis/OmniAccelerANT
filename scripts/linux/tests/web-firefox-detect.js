#!/usr/bin/env node
// web-firefox-detect.js <app dir> <image> <threshold> <out.json>: the app's inference worker plans, loads and detects on one image file in Firefox, as the Images page asks it to. See docs/source/browser-port.md#tests
'use strict';

const fs = require('node:fs');
const path = require('node:path');

const hub = path.join(__dirname, '..', '..', '..', 'third_party', 'ANTfrastructure', 'linux', 'scripts');
const { serveRoutes, within, ISOLATION } = require(path.join(hub, 'ort-web-detector-parity.js'));
const { runInFirefox } = require(path.join(__dirname, 'web-firefox.js'));

// Runs in the page.
async function detect(o) {
  const worker = new Worker(o.worker, { type: 'module' });
  const ask = (id, op, image) => new Promise((resolve) => {
    worker.onmessage = (m) => resolve(JSON.parse(m.data));
    worker.onerror = (e) => resolve({ ok: false, error: { message: e.message || 'the worker failed to start' } });
    const request = JSON.stringify({ id, op, threshold: o.threshold });
    if (image) worker.postMessage({ request, image }, [image]);
    else worker.postMessage(request);
  });
  const steps = { plan: await ask(1, 'plan') };
  if (steps.plan.ok) steps.load = await ask(2, 'load');
  if (steps.load && steps.load.ok) steps.detect = await ask(3, 'detect', await (await fetch('/image')).arrayBuffer());
  worker.terminate();
  const failed = Object.values(steps).find((step) => !step.ok);
  return { steps, isolated: globalThis.crossOriginIsolated === true, agent: navigator.userAgent, error: failed ? failed.error : null };
}

async function main() {
  const [app, image, threshold, outFile] = process.argv.slice(2);
  if (!outFile) { process.stderr.write('usage: web-firefox-detect.js <app dir> <image> <threshold> <out.json>\n'); process.exit(2); }
  const server = await serveRoutes((pathname) => {
    if (pathname === '/image') return { file: image };
    const file = within(app, pathname.slice(1));
    return file && fs.existsSync(file) ? { file } : null;
  }, ISOLATION);
  try {
    const args = { worker: '/inference/inference_worker.mjs', threshold: Number(threshold) };
    const answer = await runInFirefox(server, `(${detect})(${JSON.stringify(args)})`, { headers: ISOLATION, timeoutMs: 600000 });
    fs.writeFileSync(outFile, `${JSON.stringify(answer, null, 1)}\n`);
  } finally { server.closeAllConnections(); server.close(); }
}

main().catch((e) => { process.stderr.write(`web-firefox-detect: ${e.stack || e}\n`); process.exit(2); });
