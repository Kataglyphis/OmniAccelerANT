#!/usr/bin/env node
// web-old-addresses.js <check-docs-sidebars.js> <base URL> <hash> <old address ...>: each old address, opened cold in Chrome, must end on <hash>.
'use strict';

const { findChrome, launch, sleep } = require(require('node:path').resolve(process.argv[2] || ''));

const READY = 'flutter-view, flt-glass-pane';
const WAIT_MS = 60000;
const STEADY_MS = 2000;

function fail(message, code = 2) {
  process.stderr.write(`web-old-addresses: ${message}\n`);
  process.exit(code);
}

// Where the app takes `opened` once Flutter drew: `wanted`, or another address that stays for STEADY_MS.
async function endOf(browser, base, opened, wanted) {
  // A hash change alone is no load: about:blank first, so every address boots the app afresh.
  await browser.send('Page.navigate', { url: 'about:blank' });
  await sleep(200);
  await browser.send('Page.navigate', { url: `${base}${opened}` });
  const from = opened.slice(opened.indexOf('#'));
  let hash = '';
  let steady = 0;
  for (let waited = 0; waited < WAIT_MS; waited += 100) {
    const answer = await browser.send('Runtime.evaluate', {
      expression: `document.querySelector(${JSON.stringify(READY)}) ? location.hash : ''`, returnByValue: true });
    const now = answer.result?.result?.value || '';
    steady = now && now === hash ? steady + 100 : 0;
    hash = now || hash;
    if (hash === wanted || (hash && hash !== from && steady >= STEADY_MS)) return hash;
    await sleep(100);
  }
  return hash || 'nothing: the app never started';
}

async function main() {
  const [base, wanted, ...old] = process.argv.slice(3);
  if (!base || !wanted?.startsWith('#/') || !old.length || !old.every((a) => a.includes('#/'))) {
    fail('usage: web-old-addresses.js <check-docs-sidebars.js> <base URL> <#/page> </#/old address ...>');
  }
  const chrome = findChrome();
  if (!chrome) fail('no Chrome (CHROME_EXECUTABLE, chrome, chromium): the family image carries Chrome for Testing');
  const browser = await launch(chrome);
  const wrong = [];
  try {
    for (const address of old) {
      const end = await endOf(browser, base, address, wanted);
      if (end !== wanted) wrong.push(address);
      process.stdout.write(`${end === wanted ? 'ok  ' : 'FAIL'} ${address} ends on ${end}\n`);
    }
  } finally {
    await browser.close();
  }
  if (wrong.length) fail(`${wrong.join(', ')}: want ${wanted}`, 1);
}

main().catch((e) => fail(e.stack || String(e)));
