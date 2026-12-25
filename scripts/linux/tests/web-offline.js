#!/usr/bin/env node
// web-offline.js <app> <next app> <image> <chrome|firefox>: the app kept for offline use, across a cut connection and an update. See docs/source/browser-port.md#offline
'use strict';

const fs = require('node:fs');
const path = require('node:path');

const hub = path.join(__dirname, '..', '..', '..', 'third_party', 'ANTfrastructure', 'linux', 'scripts');
const { serveRoutes, within, ISOLATION, TYPES } = require(path.join(hub, 'ort-web-detector-parity.js'));
const { findChrome, launch, sleep } = require(path.join(hub, 'check-docs-sidebars.js'));
const { runInFirefox } = require(path.join(__dirname, 'web-firefox.js'));

// The hub's server knows a worker's files only; a page without its type is a download.
Object.assign(TYPES, { '.html': 'text/html', '.css': 'text/css', '.png': 'image/png' });

// Runs in a page beside the app, which is an iframe, so the page outlives the app's reloads.
async function drive() {
  const steps = {};
  const until = async (what, probe) => {
    for (let i = 0; i < 1200; i++) {
      const found = await probe();
      if (found) return found;
      await new Promise((resolve) => setTimeout(resolve, 100));
    }
    throw new Error(`waited two minutes for ${what}`);
  };
  const within = (what, promise) => Promise.race([promise,
    new Promise((_, reject) => setTimeout(() => reject(new Error(`waited a minute for ${what}`)), 60000))]);
  const mode = async (name) => { if (!(await fetch(`/mode/${name}`)).ok) throw new Error(`no mode ${name}`); };
  const frame = document.body.appendChild(document.createElement('iframe'));
  frame.width = 1000;
  frame.height = 700;
  const open = async () => {
    const loaded = new Promise((resolve) => { frame.onload = resolve; });
    frame.src = `/app/?visit=${Object.keys(steps).length}`;
    await within(`the page of visit ${Object.keys(steps).length}`, loaded);
    const app = frame.contentWindow;
    if (!app.document.getElementById('offline-notice')) throw new Error(`the app did not load: ${app.document.body.textContent.slice(0, 200)}`);
    await until('the app', () => app.document.querySelector('flutter-view, flt-glass-pane') && !app.document.querySelector('.loading'));
    return app;
  };
  const appCaches = async () => (await caches.keys()).filter((name) => name.startsWith('omni-app ')).sort();
  const completed = (not) => until('a complete offline copy', async () => {
    for (const name of await appCaches()) if (name !== not && await caches.match('/app/offline-complete', { cacheName: name })) return name;
    return null;
  });
  const cats = async (app) => {
    const image = await (await fetch('/image')).arrayBuffer();
    const worker = new app.Worker(new URL('inference/inference_worker.mjs', app.document.baseURI), { type: 'module' });
    const ask = (id, op, extra) => within(`the worker's ${op}`, new Promise((resolve, reject) => {
      worker.onmessage = (m) => { const answer = JSON.parse(m.data); if (answer.ok) resolve(answer); else reject(new Error(`${op}: ${JSON.stringify(answer.error)}`)); };
      worker.onerror = (e) => reject(new Error(e.message || 'the inference worker failed to start'));
      const request = JSON.stringify({ id, op, threshold: 0.4 });
      if (extra) worker.postMessage({ request, image: extra }, [extra]); else worker.postMessage(request);
    }));
    try {
      await ask(1, 'plan');
      await ask(2, 'load');
      return (await ask(3, 'detect', image)).detections.filter((d) => d.class === 15).length;
    } finally { worker.terminate(); }
  };
  // browser-check.js in an empty page whose browser lacks something.
  const hint = async (spoil) => {
    const bare = document.body.appendChild(document.createElement('iframe'));
    bare.contentDocument.body.innerHTML = '<div class="loading"></div>';
    spoil(bare.contentWindow);
    bare.contentWindow.eval(await (await fetch('/app/javascript/browser-check.js')).text());
    const notice = bare.contentDocument.getElementById('browser-notice');
    const answer = { text: notice ? notice.textContent : '', loading: !!bare.contentDocument.querySelector('.loading') };
    bare.remove();
    return answer;
  };
  const inApp = (camera) => (w) => {
    Object.defineProperty(w.navigator, 'userAgent', { get: () => 'Mozilla/5.0 (iPhone) Instagram 300.0' });
    Object.defineProperty(w.navigator, 'mediaDevices', { get: () => (camera ? { getUserMedia() {} } : undefined) });
  };
  const marked = (app) => !!app.document.querySelector('meta[name="next-build"]');
  try {
    steps.hints = { fine: await hint(() => {}), old: await hint((w) => { w.WebAssembly = undefined; }),
      inApp: await hint(inApp(false)), inAppCamera: await hint(inApp(true)) };
    let app = await open();
    const first = await completed();
    steps.online = { cats: await cats(app) };
    await mode('down');
    app = await open();
    steps.offline = { cats: await cats(app), isolated: app.crossOriginIsolated, down: await fetch('/app/version.json?x', { cache: 'no-store' }).then(() => false, () => true) };
    Object.defineProperty(app.navigator, 'onLine', { configurable: true, get: () => false });
    app.dispatchEvent(new app.Event('offline'));
    steps.notice = { text: app.document.getElementById('offline-notice').textContent };
    // A half-uploaded deployment: new files, still the old worker.
    await mode('half');
    app = await open();
    steps.half = { next: marked(app) };
    await mode('down');
    app = await open();
    steps.halfOffline = { next: marked(app) };
    await mode('next');
    app = await open();
    const second = await completed(first);
    await until('the old copy to go', async () => (await appCaches()).length === 1);
    steps.updated = { next: marked(app), renamed: first !== second };
    await mode('down');
    app = await open();
    steps.updatedOffline = { next: marked(app), cats: await cats(app) };
  } catch (error) {
    const app = frame.contentWindow;
    const page = app && { url: String(app.location), state: app.document.readyState, loading: !!app.document.querySelector('.loading'),
      files: app.performance.getEntriesByType('resource').map((e) => `${e.name} ${e.responseStatus} ${Math.round(e.duration)}`) };
    return { steps, page, error: String((error && error.stack) || error) };
  }
  return { steps, agent: navigator.userAgent };
}

async function inChrome(server, expression) {
  const chrome = findChrome();
  if (!chrome) throw new Error('no Chrome (CHROME_EXECUTABLE, chrome, chromium)');
  const browser = await launch(chrome, ['--disable-gpu'], () => {});
  try {
    await browser.send('Page.navigate', { url: `http://127.0.0.1:${server.address().port}/driver` });
    for (let i = 0; i < 300 && !browser.loaded.length; i++) await sleep(100);
    const answer = await browser.send('Runtime.evaluate', { expression, awaitPromise: true, returnByValue: true }, 900000);
    return (answer.result && answer.result.result && answer.result.result.value) || { error: JSON.stringify(answer) };
  } finally { await browser.close(); }
}

async function main() {
  const [app, next, image, engine] = process.argv.slice(2);
  if (!['chrome', 'firefox'].includes(engine)) { process.stderr.write('usage: web-offline.js <app> <next app> <image> <chrome|firefox>\n'); process.exit(2); }
  let mode = 'up';
  const server = await serveRoutes((pathname) => {
    if (pathname === '/driver') return { body: '<!doctype html><title>offline check</title><body></body>', type: 'text/html' };
    if (pathname === '/image') return { file: image };
    if (pathname.startsWith('/mode/')) { mode = pathname.slice(6); return { body: mode, type: 'text/plain' }; }
    const name = pathname.slice('/app/'.length) || 'index.html';
    const file = within(mode === 'next' || (mode === 'half' && name !== 'offline_worker.js') ? next : app, name);
    return file && fs.existsSync(file) ? { file } : null;
  }, ISOLATION);
  const [routes] = server.listeners('request');
  server.removeAllListeners('request');
  // Down is a cut connection, not an error page.
  server.on('request', (req, res) => { if (mode === 'down' && req.url.startsWith('/app/')) req.socket.destroy(); else routes(req, res); });
  let answer;
  try {
    const expression = `(${drive})()`;
    answer = engine === 'chrome' ? await inChrome(server, expression) : await runInFirefox(server, expression, { headers: ISOLATION, timeoutMs: 900000 });
  } finally { server.closeAllConnections(); server.close(); }
  const s = answer.steps || {};
  const h = s.hints;
  const want = [
    ['an old browser gets a hint in place of the loading screen', h && h.old.text.includes('too old') && !h.old.loading],
    ['an in-app browser without a camera gets a hint, no other does', h && h.inApp.text.includes('Safari or Chrome') && h.inApp.loading && !h.inAppCamera.text && !h.fine.text],
    ['two cats online', s.online && s.online.cats >= 2],
    ['two cats offline, isolated, with the server gone', s.offline && s.offline.cats >= 2 && s.offline.isolated && s.offline.down],
    ['the page says it is offline', s.notice && s.notice.text.startsWith('Offline: ')],
    ['a half-uploaded deployment is served but not kept', s.half && s.half.next && s.halfOffline && !s.halfOffline.next],
    ['a full deployment replaces the kept copy', s.updated && s.updated.next && s.updated.renamed && s.updatedOffline && s.updatedOffline.next && s.updatedOffline.cats >= 2],
  ];
  for (const [what, ok] of want) console.log(`${ok ? 'ok' : 'FAIL'} ${engine}: ${what}`);
  if (answer.error || want.some(([, ok]) => !ok)) { console.error(JSON.stringify(answer, null, 1)); process.exitCode = 1; }
}

main().catch((e) => { process.stderr.write(`web-offline: ${e.stack || e}\n`); process.exit(2); });
