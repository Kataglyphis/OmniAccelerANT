#!/usr/bin/env node
// test-web-serial-link.mjs <pkg dir>: web/esp32/esp32-serial.mjs over a stand-in port, framed by OxidANT's wasm module. See docs/source/browser-port.md#the-esp32-over-web-serial
import assert from 'node:assert/strict';
import { readFileSync } from 'node:fs';
import { dirname, resolve } from 'node:path';
import { fileURLToPath, pathToFileURL } from 'node:url';

const [pkgDir] = process.argv.slice(2);
if (!pkgDir) {
  console.error('usage: test-web-serial-link.mjs <esp32 protocol pkg dir>');
  process.exit(2);
}
const root = resolve(dirname(fileURLToPath(import.meta.url)), '../../..');
const wasm = await import(pathToFileURL(resolve(pkgDir, 'kataglyphis_esp32_proto_web.js')).href);
wasm.initSync({ module: readFileSync(resolve(pkgDir, 'kataglyphis_esp32_proto_web_bg.wasm')) });
const serial = await import(pathToFileURL(resolve(root, 'web/esp32/esp32-serial.mjs')).href);

/// A port whose board side the test drives: `board(bytes)` arrives at the page, `written()` is what the page sent.
function fakePort() {
  let toPage;
  const sent = [];
  const port = {
    baud: null,
    closed: false,
    async open({ baudRate }) {
      port.baud = baudRate;
    },
    async close() {
      port.closed = true;
    },
    readable: new ReadableStream({
      start(controller) {
        toPage = controller;
      },
    }),
    writable: new WritableStream({
      write(chunk) {
        sent.push(chunk);
      },
    }),
  };
  return {
    port,
    board: (bytes) => toPage.enqueue(bytes),
    unplug: () => toPage.error(new Error('device lost')),
    written() {
      const decoder = new wasm.Decoder();
      const messages = [];
      for (const chunk of sent.splice(0)) {
        decoder.push(chunk);
        for (let f = decoder.nextFrame(); f !== undefined; f = decoder.nextFrame()) messages.push(JSON.parse(f));
      }
      decoder.free();
      return messages;
    },
  };
}

const settle = () => new Promise((done) => setTimeout(done, 20));
const hello = {
  Hello: {
    protocol: 1,
    firmware_major: 0,
    firmware_minor: 3,
    firmware_patch: 12,
    chip: 'Esp32S3',
    mac: [0xe8, 0x06, 0x90, 0x9d, 0x3e, 0x78],
    uptime_ms: 1500,
  },
};
const frame = (message, sequence = 0) => wasm.encode(sequence, JSON.stringify(message));
let passed = 0;

async function check(name, body) {
  const fake = fakePort();
  let clock = 0;
  const events = [];
  const link = new serial.Link({ port: fake.port, wasm, onEvent: (e) => events.push(e), now: () => clock });
  await link.open();
  try {
    await body({ fake, link, events, advance: (ms) => { clock += ms; link.tick(); } });
    passed++;
  } catch (error) {
    console.error(`FAIL ${name}`);
    throw error;
  } finally {
    await link.close();
  }
}

await check('the page greets at 115200 baud until the board says hello', async ({ fake, events, advance }) => {
  assert.equal(fake.port.baud, serial.BAUD);
  await settle();
  assert.deepEqual(fake.written().map((f) => f.message), [{ HostHello: { version: wasm.protocolVersion() } }]);
  advance(serial.HELLO_RETRY_MS - 1);
  await settle();
  assert.equal(fake.written().length, 0, 'greeted again before the retry interval');
  advance(1);
  await settle();
  assert.equal(fake.written().length, 1, 'no second greeting after the retry interval');

  // Boot noise and a frame split in two, as a board that is still printing its ROM banner sends them.
  const bytes = frame(hello);
  fake.board(new TextEncoder().encode('ESP-ROM:esp32s3\r\n'));
  fake.board(bytes.slice(0, 5));
  fake.board(bytes.slice(5));
  await settle();
  assert.equal(events.length, 1);
  assert.deepEqual(
    [events[0].kind, events[0].text, events[0].firmware, events[0].mac, events[0].uptimeMs],
    ['hello', 'ESP32-S3', '0.3.12', 'E8:06:90:9D:3E:78', 1500],
  );
  advance(serial.HELLO_RETRY_MS * 3);
  await settle();
  assert.equal(fake.written().length, 0, 'greeted a board that already answered');
});

await check('telemetry, buttons and camera counts read as the desktop events', async ({ fake, events }) => {
  fake.board(frame(hello));
  fake.board(frame({ Telemetry: { uptime_ms: 9, free_heap: 200000, temperature_centi_c: -250, flags: 1, detection_count: 4 } }, 1));
  fake.board(frame({ Button: { pressed: false, count: 3 } }, 2));
  fake.board(frame({ CameraDetection: { count: 2, score_permille: 870 } }, 3));
  fake.board(frame({ Ping: { id: 5 } }, 4));
  await settle();
  const [, telemetry, button, camera] = events;
  assert.equal(events.length, 4, 'a host-bound message the board echoed became an event');
  assert.deepEqual([telemetry.kind, telemetry.flag, telemetry.temperatureCentiC, telemetry.detectionCount], ['telemetry', true, -250, 4]);
  assert.deepEqual([button.kind, button.flag, button.value], ['button', false, 3]);
  assert.deepEqual([camera.kind, camera.value, camera.scorePermille], ['camera', 2, 870]);
});

await check('commands go out as numbered frames of the same JSON', async ({ fake, link }) => {
  await settle();
  fake.written();
  link.send({ SetLed: { red: 1, green: 2, blue: 3, blink_ms: 400 } });
  link.send({ Ping: { id: 7 } });
  await settle();
  const sent = fake.written();
  assert.deepEqual(sent.map((f) => f.message), [{ SetLed: { red: 1, green: 2, blue: 3, blink_ms: 400 } }, { Ping: { id: 7 } }]);
  assert.equal(sent[1].sequence, sent[0].sequence + 1);
  assert.throws(() => link.send({ Launch: {} }), (error) => error.name === 'message-unreadable');
});

await check('a silent board is disconnected after 6 s, once', async ({ fake, events, advance }) => {
  fake.board(frame(hello));
  await settle();
  advance(serial.IDLE_MS - 1);
  assert.equal(events.length, 1);
  advance(1);
  advance(serial.IDLE_MS);
  assert.deepEqual(events.slice(1).map((e) => [e.kind, e.text]), [['disconnected', 'no frames for 6 s; is the board still running?']]);
  assert.throws(() => serial.send('{"Ping":{"id":1}}'), /no ESP32 link is open/);
});

await check('an unplugged board is a disconnect with the reason', async ({ fake, events }) => {
  fake.unplug();
  await settle();
  assert.equal(events.at(-1).kind, 'disconnected');
  assert.match(events.at(-1).text, /read failed: .*device lost/);
});

await check('a lost link frees the port, and a late frame does not bring it back', async ({ fake, link, events, advance }) => {
  fake.board(frame(hello));
  await settle();
  fake.board(frame(hello, 1));
  advance(serial.IDLE_MS);
  await settle();
  assert.deepEqual(events.map((e) => e.kind), ['hello', 'disconnected']);
  assert.equal(link.connected, false);
  assert.ok(fake.port.closed, 'the port stayed open for no one');
});

{
  const attempts = [];
  const load = serial.keep(async (attempt) => {
    attempts.push(attempt);
    if (attempt === 0) throw new Error('offline');
    return 'module';
  });
  await assert.rejects(load(), /offline/);
  assert.deepEqual(await Promise.all([load(), load()]), ['module', 'module'], 'a failed load was kept');
  assert.deepEqual(attempts, [0, 1], 'a load that worked ran again');
  passed++;
}

{
  const browser = new EventTarget();
  let changes = 0;
  serial.watchPorts(() => changes++, browser);
  for (const type of ['connect', 'disconnect']) browser.dispatchEvent(new Event(type));
  assert.equal(changes, 2, 'a board plugged in or out went unnoticed');
  passed++;
}

{
  const fake = fakePort();
  const events = [];
  const link = new serial.Link({ port: fake.port, wasm, onEvent: (e) => events.push(e) });
  await link.open();
  await link.close();
  assert.ok(fake.port.closed, 'the port stayed open');
  assert.deepEqual(events, [], 'a requested close reported a disconnect');
  passed++;
}

assert.deepEqual(serial.deviceOf({ usbVendorId: 0x303a, usbProductId: 0x1001 }, 2), {
  path: 'serial:2',
  serialNumber: null,
  product: null,
  manufacturer: 'Espressif',
  vendorId: 0x303a,
  productId: 0x1001,
  espressif: true,
});
assert.equal(serial.deviceOf({}, 0).espressif, false);
const dismissed = { requestPort: async () => { throw Object.assign(new Error('none'), { name: 'NotFoundError' }); } };
assert.equal(await serial.requestPort(dismissed), false);
const refused = { requestPort: async () => { throw Object.assign(new Error('blocked'), { name: 'SecurityError' }); } };
await assert.rejects(serial.requestPort(refused), /blocked/);
passed++;

console.log(`web serial link: ${passed} checks passed`);
