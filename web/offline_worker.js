// The app's service worker: online every file comes from the network, offline from the files it kept. See docs/source/browser-port.md#offline
'use strict';

// scripts/linux/web-offline-files.py writes the build's id and each file's SHA-256 here; empty, the worker keeps nothing.
const BUILD = { id: '', files: {} };

const ROOT = self.registration.scope;
// The released app and the develop demo share one origin, so the scope is part of the name.
const PREFIX = `omni-app ${ROOT} `;
const NAME = PREFIX + BUILD.id;
const COMPLETE = new URL('offline-complete', ROOT).href;

// The file a URL names, without its query; null outside the app.
function fileOf(url) {
  const { origin, pathname } = new URL(url);
  const plain = origin + pathname;
  return plain.startsWith(ROOT) ? decodeURIComponent(plain.slice(ROOT.length)) || 'index.html' : null;
}

const keyOf = (file) => new URL(encodeURI(file), ROOT).href;

// Stores a response if its bytes are this build's: a file of a newer deployment must never mix with the kept ones.
async function keep(file, response) {
  if (response.status !== 200) return false;
  const bytes = await response.arrayBuffer();
  const digest = new Uint8Array(await crypto.subtle.digest('SHA-256', bytes));
  if (Array.from(digest, (b) => b.toString(16).padStart(2, '0')).join('') !== BUILD.files[file]) return false;
  const headers = new Headers(response.headers);
  // The body is already decoded.
  for (const name of ['Content-Encoding', 'Content-Length']) headers.delete(name);
  await (await caches.open(NAME)).put(keyOf(file), new Response(bytes, { headers }));
  return true;
}

const kept = async (file) => !!(await caches.match(keyOf(file), { cacheName: NAME }));

// This build's files once a page completed them, else the last completed build's.
async function offlineCache() {
  const names = (await caches.keys()).filter((name) => name.startsWith(PREFIX));
  for (const name of [NAME, ...names]) {
    if (names.includes(name) && await caches.match(COMPLETE, { cacheName: name })) return name;
  }
  return NAME;
}

async function answer(event, file) {
  try {
    const response = await fetch(event.request);
    if (Object.hasOwn(BUILD.files, file) && response.status === 200) {
      const copy = response.clone();
      // A full disk only costs the offline copy.
      event.waitUntil(kept(file).then((known) => known || keep(file, copy)).catch(() => {}));
    }
    return response;
  } catch (error) {
    const response = await caches.match(keyOf(file), { cacheName: await offlineCache() });
    if (response) return response;
    throw error;
  }
}

// Keeps what the page has loaded and what the last build kept; only a full set replaces that build.
async function complete(urls) {
  const last = (await caches.keys()).filter((name) => name.startsWith(PREFIX) && name !== NAME);
  const files = new Set(['index.html', ...urls.map(fileOf)]);
  for (const name of last) for (const { url } of await (await caches.open(name)).keys()) files.add(fileOf(url));
  for (const file of files) {
    if (!Object.hasOwn(BUILD.files, file) || await kept(file)) continue;
    const before = last.length ? await caches.match(keyOf(file), { cacheName: last[0] }) : null;
    if (before && await keep(file, before)) continue;
    if (await keep(file, await fetch(keyOf(file)))) continue;
    // The browser's own cache may still hold the last build's bytes.
    if (!await keep(file, await fetch(keyOf(file), { cache: 'reload' }))) return;
  }
  await (await caches.open(NAME)).put(COMPLETE, new Response(BUILD.id));
  for (const name of last) await caches.delete(name);
}

self.addEventListener('install', () => self.skipWaiting());
self.addEventListener('activate', (event) => event.waitUntil(self.clients.claim()));

self.addEventListener('message', (event) => {
  if (BUILD.id && event.data && Array.isArray(event.data.loaded)) event.waitUntil(complete(event.data.loaded).catch(() => {}));
});

self.addEventListener('fetch', (event) => {
  const { request } = event;
  if (!BUILD.id || request.method !== 'GET' || request.headers.has('Range')) return;
  const file = fileOf(request.url);
  // The inference worker keeps the models itself, by the hash in their path.
  if (file === null || /^models\/[0-9a-f]{64}\//.test(file)) return;
  event.respondWith(answer(event, file));
});
