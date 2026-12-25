# AI Playground

The AI Playground page (`/aiPlayground`, `lib/Pages/AiPlaygroundPage/`) chats with a language model
and shows how fast it answers. It is LAI-F1 and LAI-F2 of
[ANTfrastructure's language-AI plan](https://github.com/Kataglyphis/ANTfrastructure/blob/develop/docs/language-ai.md),
built from [ANThology's chat widgets](https://github.com/Kataglyphis/ANThology/blob/develop/docs/chat-widgets.md)
and [OxidANT's text bridge](https://github.com/Kataglyphis/OxidANT/blob/develop/docs/text.md).

## One place for the AI pages

`ai_page_frame.dart` gives four modes the same column, heading and switch. The switch shows only what the build runs.

| Mode | Route | Where |
| --- | --- | --- |
| Chat | `/aiPlayground` | every platform |
| Agent | `/aiPlayground` | Linux, Windows, the web ([below](#agent-mode)) |
| Images | `/imageDetection` | Linux, Windows, Android, the web ([browser-port.md § *Provenance*](browser-port.md#provenance)) |
| Speech | `/speechToText` | Linux |

An empty conversation says what to do first. It shows the model to load and what that model is good for, then
questions to try. Until a model can answer, the field is shut and says why. After the first message the model moves
under *Model and settings*.

## Where the answers come from

| Source | Platforms | How |
| --- | --- | --- |
| Endpoint | every platform | An OpenAI-compatible server by base URL, model and optional API key. The default is `http://127.0.0.1:18200` with `smollm2_135m_instruct-cpu`, OrchestrANT's `orchestrant-serve` on ModelANT's SmolLM2 |
| Local model | Linux, Windows | A model from OxidANT's `llm.lock`, downloaded in the app ([below](#downloading-a-model)), run in the app's process on the chain's ONNX Runtime GenAI with the CPU, CUDA or DirectML provider |
| Local model | web | ModelANT's SmolLM2-135M web export in the browser's inference worker on ORT Web, WebGPU or CPU; the web's default ([browser-port.md § *Text AI*](browser-port.md#text-ai)) |

Native builds go through OxidANT's `text_generate`, which streams each piece as it is decoded. The
web build's endpoint source has no such bridge, so it asks the endpoint for a stream and shows each piece as its bytes
arrive; a server that answers whole instead is shown at once, with a decode rate of 0 and the request's
whole time as the time to the first token. The native local
option is offered only where `text_local_available` loads the chain GenAI, which every desktop package carries.
The NVIDIA packages also carry its CUDA half. DirectML needs no further file.

The local source offers OxidANT's `textProviders()`: `cpu`, `cuda` or `dml` for each device that
loads. `inferenceDevices()` probes them once per process, when the settings show. A provider that cannot load is not
offered. A saved one that cannot load gives way to the first that can. GenAI never falls back, so the chip
(`genai on dml`) names the provider that runs.

## Downloading a model

No path is typed (backlog F5). With the local source on Linux and Windows the page lists the models of OxidANT's
`resources/models/llm.lock`, compiled into the core, with the size a HEAD request reports, and downloads one on
click into `<support directory>/models/llm/` (`native_model_store.dart`, `native_model_panel.dart`; the Rust side is
[OxidANT's text.md § *Downloading a model*](https://github.com/Kataglyphis/OxidANT/blob/develop/docs/text.md#downloading-a-model)).

- Progress streams per MiB; *Cancel download* ends it, and nothing is kept.
- The archive is checked against the lock's SHA-256 before it is unpacked. A changed byte deletes it and the page
  says *The download failed its SHA-256 check and was deleted*. Every `TextModelFailureKind` has its sentence in
  `describeModelFailure`.
- Unpacking goes through a scratch directory and one rename and refuses entries outside the model's directory.
- A model unpacked before, by the app or by the hub's `fetch-data-lock.py`, is found by its stamp and used on load.
  The directory in use is the saved `modelDir`; a message waits until there is one.

The web build has no such list: its *Local* source is the browser model the site mirrors, each file checked by
SHA-256 in the worker, and a mismatch is worded the same way ([browser-port.md § *Text AI*](browser-port.md#text-ai)).

## The web build's endpoint client

The web build asks for a stream (`'stream': true`, with `stream_options.include_usage` so the token counts
come last), by the owner's decision of 2026-11-16 that replaced LAI-F2's whole answer. It reads whatever comes, in plain Dart that also runs on the VM:

| File | What it does |
| --- | --- |
| `endpoint_reply.dart` | Reads a reply: the `data:` lines of an event stream, or a body without any as one whole answer. Splits thinking from the answer |
| `endpoint_chat.dart` | The client: the request, the limit, Stop, and the `piece` and `done` events the page takes from the bridge on native builds |
| `web_endpoint.dart` | The browser half only: `fetch`, its abort, and the body's bytes as they arrive |

- **A server's error is shown in its own words.** An `error` in a 200 answer or in a stream line
  ends the answer with its text, whether it is an object with a `message` (OpenAI) or the text
  itself (Ollama). A status outside 200 to 299 fails with `the endpoint answered HTTP <status>:` and
  the first 2000 bytes of the body. An answer without choices, or one that is no JSON, says so and
  shows its start; an empty one says that it is empty.
- **Thinking is not the answer.** `reasoning_content` (llama-server, vLLM) and `reasoning` (Ollama)
  are counted and never shown. So is a `<think>...</think>` block inside the text, also one that
  never closes or whose tag is cut over two chunks, and the white space that follows the block.
  Tags other than `<think>` pass through as text. The rules are those of OxidANT's `answer.rs`,
  which native builds run since the pin of 2026-11-12.
- **A `</think>` without its `<think>`** means the chat template opened the block in the prompt, so
  all text before it was thinking. A whole answer shows none of it. A stream has shown it by then
  and cannot take it back; the answer follows it.
- **A reply without a word is a failure, not an empty bubble**: `the model gave no answer
  (finish_reason length): it spent its budget thinking (412 characters of thinking, 128 tokens);
  set a larger maximum of new tokens or switch thinking off at the endpoint`. A model that only
  thought and ended by itself reads `it only thought (...); switch thinking off at the endpoint`,
  because a larger budget does not help there. Without thinking the message is its first part
  alone. The thinking itself is shown nowhere yet.
- **A silent endpoint fails after 300 s**, OxidANT's limit for a request. Here it runs until the
  first byte and again after each one, and the request is aborted when it passes. A server sends
  a whole answer only when the model is done, so for such a server this limits the whole answer.
- **Stop** aborts the request. The answer keeps the text it had and is marked as stopped.

A streamed answer is read piece by piece, and the time to the first
token and the decode rate are then measured as OxidANT measures them. Native builds read replies
in OxidANT, not here. There a reply without words ends as the `noAnswer` failure, and the page
shows its sentence.

Each failure kind has its sentence in `lib/Pages/AiPlaygroundPage/text_failure.dart`. The page shows it with
the bridge's own message small under it. The switch
is exhaustive, so a kind OxidANT adds fails the build until it has a case. To add one, put the
`aiError…` key with its `@` entry in `lib/l10n/app_en.arb`, and the
German string in `app_de.arb`. Run `flutter gen-l10n` in the image and commit the regenerated
`lib/l10n/app_localizations*.dart`. Then add the case to the switch and to
`test/text_failure_test.dart`.

## Saved settings

Every change is saved at once and restored at the next start: a JSON file,
`ai_playground_settings.json`, in the app's support directory on native builds, and the browser's
local storage on the web (`playground_settings_store.dart`). **The API key is never written.**
`PlaygroundSettings.toJson` leaves it out, every store writes only that encoding, and the key lives
in memory until the app closes. A file that cannot be read shows its error above the conversation
and the defaults apply.

## Seed, JSON schema and stop strings

Under the temperature the form takes a seed (empty draws a fresh answer each time), a JSON schema
the answer must follow (empty for free text) and stop strings, one per line. The web build sends
them as OpenAI's `seed`, `response_format` (`{"type": "json_schema", "json_schema": {"name":
"response", "schema": ..., "strict": true}}`) and `stop` (`endpoint_request.dart`); a field left
empty is left out of the request. A schema that is not a JSON object fails the request with its
error. Native builds hand all three to OxidANT's `text_generate`: its endpoint backend sends the
same three fields, and a local model takes the seed as GenAI's `random_seed`, the schema through
llguidance and the stop strings itself, ending with finish reason `stop`. A local model without
llguidance answers a schema with `json_schema is unsupported on this lane`, shown above the
conversation. GenAI has llguidance on Windows x64 and arm64.
In the browser, llguidance runs in OxidANT's `kataglyphis_text_web`.

## Using it

Each message is sent with the system prompt and the whole conversation before it. While an answer
runs, the button stops it after its current token, and the answer is marked as stopped. Under each
finished answer the page shows the token count, the time to the first token and the decode rate. A
failure, such as an unreachable endpoint or a missing model, appears above the conversation.
"New conversation" clears it and brings the start back.

## Agent mode

On Linux, Windows and the web the switch offers the agent. Android leaves it out until it runs
text locally (TP-W2.4). The agent is OxidANT's Rust loop. Natively it is `agent_run`. On the web it is
`WebAgent` in the inference worker. Its read tools are `detection_history`, `webcam_status`,
`image_detection_status` and `esp32_status`. Natively Rust answers them. The worker answers each as a target
without the data. The app adds its acts (`lib/Pages/AiPlaygroundPage/agent/agent_acts.dart`):

| Act | Runs where |
| --- | --- |
| `start_camera`, `stop_camera` | Linux, Windows, on the open Stream page; else `start_camera` is refused |
| `set_detection_classes`, `set_detection_threshold` | Linux, Windows; a running camera restarts with them |
| `clear_detection_history` | Linux, Windows; OxidANT's `clear_detection_history` |
| `set_esp32_led` | where `esp32Available` |
| `set_observant_settings` | the web: `rotate`, `score`, `name` or `classes` to ObservANT's `/settings` |

Every target has the same names; one that cannot run an act does not offer it. An act runs only after
Approve in ANThology's `AgentRunView`; Deny sends the model the reason. ObservANT's refusal is a tool error.

Natively the run uses Qwen3-0.6B from the catalog when it is downloaded (`qwen3_0_6b-dml` first, listed only on
Windows), otherwise the configured endpoint. On the web it runs on the loaded browser model. Until one is loaded, it
runs on the configured endpoint through the hub's `endpoint-generate.mjs` (TP-W6.11). The server must allow the
page's origin (CORS). The picker offers SmolLM2 and Qwen3-0.6B. Under the question the page names who
answers it.

## Tests

`test/ai_playground_test.dart` drives the controller and the view with a fake backend: streaming,
the figures, the conversation history, waiting and stopping, and a failure. It also checks that the
bridge client hands the settings to a mocked Rust core.

`test/endpoint_reply_test.dart` and `test/endpoint_chat_test.dart` run on the VM and in Chrome. The
first reads stream lines, whole answers and `<think>` blocks, also a closing tag alone. The second
drives the client through a fake transport: both reply forms, the three places thinking arrives in,
a reply that was only thinking, a server's errors, both silences, Stop, and a body cut inside a line
or a character. The 300 s limit is tested as a short one; no test waits 300 s.
`test/web_endpoint_test.dart` runs in Chrome only, on a fake `fetch`
(`test/support/fake_fetch.dart`): the request, its abort, the failures above as the page shows
them, and a body read as it arrives. No test talks to a real server.

`test/ai_playground_settings_test.dart` saves settings with a planted API key, reads every byte
under the store's directory and finds no trace of it, then restores the rest in a second controller,
as a restart does. It also covers a broken file, a store that cannot write, the default store through
the mocked support directory, the request body and the three new fields.

`test/agent_mode_test.dart` maps every bridge event, runs an approved act before its result, never a denied one,
refuses bad arguments, picks the model and drives the panel to Approve. It also checks the ObservANT act.
`test/browser_text_test.dart` covers the browser bridge and the picker. `test/text_engine_web_test.dart` covers the
worker's agent steps in Chrome. browser-port.md § Tests runs the loop on the tiny model.
`integration_test/agent_test.dart` runs OxidANT's loop in the built app (Linux under Xvfb, both Windows lanes in
`desktop_test.dart`): a scripted loopback endpoint calls `webcam_status`, `set_detection_threshold` and
`clear_detection_history` in that order; the read is answered in Rust, the first act approved and applied, the
second denied and never run, and each turn sends the results before it. A reordered script fails it. The tiny model,
forced to `webcam_status`, calls it each step until the step budget ends the run.

`test/native_model_panel_test.dart` drives the download panel against a mocked core: the catalog with its sizes,
progress, the model put in use, a failed SHA-256 check, cancel, a model found on load, and a sentence for every
failure kind.

`integration_test/text_generate_test.dart` runs on the Linux lanes in the built app, under Xvfb, and on both
Windows lanes (`desktop_test.dart`), against the chain GenAI through OxidANT's bridge. The lane writes the hub's tiny
GenAI model (`tiny-genai-model.py`) and names a download root (`KATAGLYPHIS_LLM_MODEL_ROOT`). The test packs the
tiny model as a `.tgz`, serves it from loopback with one byte changed (refused as `hashMismatch`, nothing left) and
whole (unpacked, decodes `defg`). Then the page's own store downloads SmolLM2-135M from the catalog's GitHub URL,
and its answer to "What is the capital of France?" must contain `Paris`. Greedy decoding of `abc` must give exactly
`defg`. A third test points the playground at a
recording loopback server and checks that the request body carries `seed`, `response_format` and
`stop`. An unset model directory fails the test rather than skipping it.

The browser's model: `test/browser_text_test.dart` drives the page against a fake engine (plan on
sight, load on click, streaming, stop, refusals), and `test/text_engine_web_test.dart` runs the worker
binding in Chrome. The web lane then runs `scripts/linux/tests/test-web-text-generation.sh` on the
built app: [browser-port.md § *Tests*](browser-port.md#tests).
