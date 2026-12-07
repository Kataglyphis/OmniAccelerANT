#!/usr/bin/env node
// test-endpoint-tool-calls.mjs: web/javascript/endpoint-generate.mjs replays the hub's tool-call contract (CON308): requests, whole answers and streams. See docs/source/browser-port.md#tests
import assert from 'node:assert/strict';
import { readFileSync } from 'node:fs';
import { dirname, resolve } from 'node:path';
import { fileURLToPath, pathToFileURL } from 'node:url';

const root = resolve(dirname(fileURLToPath(import.meta.url)), '../../..');
const contract = JSON.parse(readFileSync(resolve(root, 'third_party/ANTfrastructure/shared/contracts/openai-tool-calls.json'), 'utf8'));
const { StreamReader, chatRequest, readAnswer } = await import(pathToFileURL(resolve(root, 'web/javascript/endpoint-generate.mjs')).href);

// A request error is the contract's kind, an answer's or a stream's a substring of the message, as in every binding.
function outcome(run, errorOf) {
  try { return run(); } catch (error) { return { error: errorOf(error) }; }
}

function check(name, got, expect, byKind) {
  if ('error' in expect) {
    assert.deepEqual(Object.keys(got), ['error'], `${name}: ${JSON.stringify(got)}`);
    if (byKind) assert.equal(got.error.kind, expect.error, name);
    else assert.ok(got.error.message.includes(expect.error), `${name}: ${got.error.message}`);
  } else {
    assert.deepEqual(got, expect, name);
  }
}

const errorOf = (error) => ({ kind: error.code, message: error.message });
let passed = 0;
for (const item of contract.requests) {
  const { name, expect, ...request } = item;
  const got = outcome(() => ({ body: chatRequest(request) }), errorOf);
  check(name, got, expect, true);
  passed++;
}
for (const item of contract.answers) {
  const got = outcome(() => readAnswer(item.body), errorOf);
  check(item.name, got, item.expect, false);
  passed++;
}
for (const item of contract.stream) {
  const got = outcome(() => {
    const reader = new StreamReader();
    for (const line of item.lines) {
      reader.push(line);
      if (reader.done) break;
    }
    return reader.result();
  }, errorOf);
  check(item.name, got, item.expect, false);
  passed++;
}
const total = contract.requests.length + contract.answers.length + contract.stream.length;
assert.ok(total >= 20, `the contract holds ${total} endpoint cases, fewer than the 20 it had`);
console.log(`OK: endpoint-generate.mjs replays ${passed} tool-call cases (${contract.requests.length} requests, ${contract.answers.length} answers, ${contract.stream.length} streams)`);
