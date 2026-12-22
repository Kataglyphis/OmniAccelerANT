// TP-W8.5: the ESP32 over Web Serial, framed by OxidANT's protocol crate as wasm, with the desktop link's rules. See docs/source/browser-port.md#the-esp32-over-web-serial
// The desktop link is OxidANT's crates/esp32/src/link.rs: 115200 baud, a HostHello every 500 ms until the board's Hello,
// and a disconnect after 6 s without a frame. Every event crosses to Dart as the JSON of OxidANT's Esp32Event.

export const BAUD = 115200;
export const HELLO_RETRY_MS = 500;
export const IDLE_MS = 6000;
export const ESPRESSIF_VID = 0x303a;
const TELEMETRY_BUTTON_DOWN = 1;

/// Keeps what `load(attempt)` gives; a failed load is forgotten, so the next call tries again.
export function keep(load) {
  let result = null;
  let attempt = 0;
  return () => {
    result ??= load(attempt++).catch((error) => {
      result = null;
      throw error;
    });
    return result;
  };
}

/// OxidANT's protocol module, beside this file; Chromium never asks a failed address again, so a retry has its own.
const protocol = keep(async (attempt) => {
  const module = await import(`./kataglyphis_esp32_proto_web.js${attempt > 0 ? `?retry=${attempt}` : ''}`);
  await module.default();
  return module;
});

/// Whether this browser offers Web Serial at all: Firefox and Safari do not, nor an insecure origin.
export function available() {
  return typeof navigator !== 'undefined' && 'serial' in navigator && globalThis.isSecureContext !== false;
}

/// The ports this origin may open, as OxidANT's Esp32Device; Web Serial names no path, so a port is its index.
export async function ports(serial = navigator.serial) {
  const granted = await serial.getPorts();
  return JSON.stringify(granted.map((port, index) => deviceOf(port.getInfo(), index)));
}

/// Calls `onChange` when a granted board is plugged in or out: the ports are numbered anew then.
export function watchPorts(onChange, serial = navigator.serial) {
  for (const type of ['connect', 'disconnect']) serial.addEventListener(type, () => onChange());
}

export function deviceOf(info, index) {
  const vendorId = info.usbVendorId ?? 0;
  return {
    path: `serial:${index}`,
    serialNumber: null,
    product: null,
    manufacturer: vendorId === ESPRESSIF_VID ? 'Espressif' : null,
    vendorId,
    productId: info.usbProductId ?? 0,
    espressif: vendorId === ESPRESSIF_VID,
  };
}

/// Asks the user for a port; needs the click that called it. A dismissed chooser is not an error.
export async function requestPort(serial = navigator.serial) {
  try {
    await serial.requestPort();
    return true;
  } catch (error) {
    if (error?.name === 'NotFoundError') return false;
    throw error;
  }
}

function empty(kind) {
  return {
    kind,
    text: null,
    value: null,
    flag: null,
    scorePermille: null,
    firmware: null,
    protocol: null,
    mac: null,
    uptimeMs: null,
    freeHeap: null,
    temperatureCentiC: null,
    detectionCount: null,
  };
}

/// A board-sent message as OxidANT's Esp32Event (src/api/esp32.rs); null for a host-bound one.
export function eventOf(message) {
  const [name] = Object.keys(message);
  const body = message[name];
  const event = empty(name.toLowerCase());
  switch (name) {
    case 'Hello':
      event.text = body.chip === 'Esp32S3' ? 'ESP32-S3' : 'ESP32';
      event.firmware = `${body.firmware_major}.${body.firmware_minor}.${body.firmware_patch}`;
      event.protocol = body.protocol;
      event.mac = body.mac.map((byte) => byte.toString(16).toUpperCase().padStart(2, '0')).join(':');
      event.uptimeMs = body.uptime_ms;
      return event;
    case 'Telemetry':
      event.uptimeMs = body.uptime_ms;
      event.freeHeap = body.free_heap;
      event.temperatureCentiC = body.temperature_centi_c;
      event.flag = (body.flags & TELEMETRY_BUTTON_DOWN) !== 0;
      event.detectionCount = body.detection_count;
      return event;
    case 'Pong':
      event.value = body.id;
      return event;
    case 'Ack':
      event.value = body.command;
      return event;
    case 'Button':
      event.flag = body.pressed;
      event.value = body.count;
      return event;
    case 'Error':
      event.value = body.code;
      return event;
    case 'CameraDetection':
      event.kind = 'camera';
      event.value = body.count;
      event.scorePermille = body.score_permille;
      return event;
    default:
      // Host-bound messages echoed by a confused board are ignored, as on the desktop.
      return null;
  }
}

/// One open port: a read loop through the wasm decoder and a writer for encoded frames.
export class Link {
  constructor({ port, wasm, onEvent, now = () => performance.now() }) {
    this.port = port;
    this.wasm = wasm;
    this.onEvent = onEvent;
    this.now = now;
    this.connected = false;
    this.closed = false;
    this.sequence = 0;
    this.lastHello = -Infinity;
    this.lastFrame = now();
  }

  async open() {
    await this.port.open({ baudRate: BAUD });
    this.writer = this.port.writable.getWriter();
    this.decoder = new this.wasm.Decoder();
    this.timer = setInterval(() => this.tick(), 100);
    this.tick();
    this.reading = this.readLoop();
  }

  /// The handshake and the idle rule, checked between reads.
  tick() {
    if (this.closed) return;
    const now = this.now();
    if (!this.connected && now - this.lastHello >= HELLO_RETRY_MS) {
      this.lastHello = now;
      this.send({ HostHello: { version: this.wasm.protocolVersion() } });
    }
    if (this.connected && now - this.lastFrame >= IDLE_MS) {
      this.end('no frames for 6 s; is the board still running?');
    }
  }

  send(message) {
    if (this.closed) throw new Error('no ESP32 link is open');
    const frame = this.wasm.encode(this.sequence, JSON.stringify(message));
    this.sequence = (this.sequence + 1) & 0xffff;
    this.writer.write(frame).catch((error) => this.end(`write failed: ${error}`));
  }

  async readLoop() {
    const reader = this.port.readable.getReader();
    this.reader = reader;
    try {
      for (;;) {
        const { value, done } = await reader.read();
        if (done) break;
        this.push(value);
      }
      this.end('the port closed');
    } catch (error) {
      this.end(`read failed: ${error}`);
    } finally {
      reader.releaseLock();
    }
  }

  push(bytes) {
    // What was still on its way when the link was lost must not bring it back.
    if (this.closed) return;
    try {
      this.decoder.push(bytes);
    } catch {
      // As on the desktop: a full buffer resynchronises instead of failing the link.
      this.decoder.free();
      this.decoder = new this.wasm.Decoder();
    }
    for (let frame = this.decoder.nextFrame(); frame !== undefined; frame = this.decoder.nextFrame()) {
      this.lastFrame = this.now();
      const event = eventOf(JSON.parse(frame).message);
      if (event === null) continue;
      if (event.kind === 'hello') this.connected = true;
      this.onEvent(event);
    }
  }

  /// Closes once; a reason is reported as a `disconnected` event, a requested close reports nothing.
  end(reason) {
    if (this.closed) return;
    this.closed = true;
    this.connected = false;
    clearInterval(this.timer);
    if (reason) {
      // As on the desktop, a lost link gives its port back at once.
      this.close();
      const event = empty('disconnected');
      event.text = reason;
      this.onEvent(event);
    }
  }

  /// Ends the link and frees the port; every call gives the same promise.
  close() {
    this.closing ??= this.release();
    return this.closing;
  }

  async release() {
    this.end(null);
    await this.reader?.cancel().catch(() => {});
    await this.reading?.catch(() => {});
    this.writer?.releaseLock();
    this.decoder?.free();
    await this.port.close().catch(() => {});
  }
}

let live = null;

/// Opens port `serial:<index>` and calls `onEvent` with each event's JSON until disconnect().
export async function connect(path, onEvent, serial = navigator.serial) {
  if (live) throw new Error('the ESP32 link is already open; disconnect it first');
  const index = Number(path.replace(/^serial:/, ''));
  const port = (await serial.getPorts())[index];
  if (!port) throw new Error(`no granted serial port ${path}; add the board again`);
  const link = new Link({ port, wasm: await protocol(), onEvent: (event) => onEvent(JSON.stringify(event)) });
  live = link;
  try {
    await link.open();
  } catch (error) {
    live = null;
    throw new Error(`opening ${path} failed: ${error}`);
  }
}

/// Sends one host message, as its serde JSON (`{"Ping":{"id":1}}`).
export function send(messageJson) {
  if (!live || live.closed) throw new Error('no ESP32 link is open');
  live.send(JSON.parse(messageJson));
}

export async function disconnect() {
  const link = live;
  live = null;
  await link?.close();
}
