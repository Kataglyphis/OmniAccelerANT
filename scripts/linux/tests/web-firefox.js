// runInFirefox(server, expression, timeoutMs): what a page's expression answers in the image's Firefox, headless. The page posts it back, so no driver is needed. See docs/source/browser-port.md#tests
'use strict';

const { spawn } = require('node:child_process');
const fs = require('node:fs');
const os = require('node:os');
const path = require('node:path');

/** FIREFOX_EXECUTABLE, else the Firefox of the image's Playwright; empty when there is none. */
function findFirefox(env = process.env) {
  if (env.FIREFOX_EXECUTABLE) return env.FIREFOX_EXECUTABLE;
  const root = env.PLAYWRIGHT_BROWSERS_PATH || '/opt/ms-playwright';
  const builds = fs.existsSync(root) ? fs.readdirSync(root).filter((name) => /^firefox-\d+$/.test(name)) : [];
  builds.sort((a, b) => Number(b.slice(8)) - Number(a.slice(8)));
  return builds.map((name) => path.join(root, name, 'firefox', 'firefox')).find((file) => fs.existsSync(file)) || '';
}

const page = (expression) => `<!doctype html><meta charset="utf-8"><title>firefox check</title><script type="module">
let answer;
try { answer = await (${expression}); } catch (e) { answer = { error: String(e && e.stack || e) }; }
await fetch('/firefox-answer', { method: 'POST', body: JSON.stringify(answer) });
</script>`;

/** Adds the page and its answer to a serveRoutes server; every other request stays the server's own. */
function answerFrom(server, expression, headers) {
  const [routes] = server.listeners('request');
  return new Promise((resolve, reject) => {
    server.removeAllListeners('request');
    server.on('request', (req, res) => {
      if (req.url === '/firefox') { res.writeHead(200, { ...headers, 'Content-Type': 'text/html' }).end(page(expression)); return; }
      if (req.method !== 'POST' || req.url !== '/firefox-answer') { routes(req, res); return; }
      const parts = [];
      req.on('data', (part) => parts.push(part));
      req.on('end', () => {
        res.writeHead(204, headers).end();
        try { resolve(JSON.parse(Buffer.concat(parts).toString('utf8'))); } catch (e) { reject(e); }
      });
    });
  });
}

async function runInFirefox(server, expression, { headers = {}, timeoutMs = 1800000 } = {}) {
  const firefox = findFirefox();
  if (!firefox) throw new Error('no Firefox (FIREFOX_EXECUTABLE, or Playwright\'s under PLAYWRIGHT_BROWSERS_PATH)');
  const profile = fs.mkdtempSync(path.join(os.tmpdir(), 'web-firefox-'));
  const answer = answerFrom(server, expression, headers);
  // A group of its own, since Firefox leaves content processes behind when only the parent is killed.
  const browser = spawn(firefox, ['--headless', '--no-remote', '--profile', profile, `http://127.0.0.1:${server.address().port}/firefox`],
    { detached: true, stdio: ['ignore', 'ignore', 'pipe'] });
  let said = '';
  browser.stderr.on('data', (part) => { said = (said + part).slice(-2000); });
  let timer;
  try {
    return await Promise.race([
      answer,
      new Promise((_, reject) => { browser.on('error', reject); browser.on('exit', (code) => reject(new Error(`Firefox left with ${code}: ${said}`))); }),
      new Promise((_, reject) => { timer = setTimeout(() => reject(new Error(`Firefox gave no answer in ${timeoutMs} ms: ${said}`)), timeoutMs); }),
    ]);
  } finally {
    clearTimeout(timer);
    const gone = new Promise((resolve) => browser.on('exit', resolve));
    if (browser.pid && browser.exitCode === null && browser.signalCode === null) { process.kill(-browser.pid, 'SIGKILL'); await gone; }
    fs.rmSync(profile, { recursive: true, force: true, maxRetries: 5, retryDelay: 200 });
  }
}

module.exports = { answerFrom, findFirefox, runInFirefox };
