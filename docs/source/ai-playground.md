# The Assistant

The Assistant page (`/aiPlayground`, `lib/Pages/AiPlaygroundPage/`) chats with a language model
and shows how fast it answers. It is LAI-F1 and LAI-F2 of
[ANTfrastructure's language-AI plan](https://github.com/Kataglyphis/ANTfrastructure/blob/develop/docs/language-ai.md),
built from [ANThology's chat widgets](https://github.com/Kataglyphis/ANThology/blob/develop/docs/chat-widgets.md)
and [OxidANT's text bridge](https://github.com/Kataglyphis/OxidANT/blob/develop/docs/text.md).

## Chat, agent and files

`ai_page_frame.dart` gives the modes the same column, heading and switch. The switch shows only what the build runs.

| Mode | Route | Where |
| --- | --- | --- |
| Chat | `/aiPlayground` | everywhere but on the page ObservANT serves |
| Agent | `/aiPlayground` | Linux, Windows, the web ([below](#agent-mode)) |
| Files | `/aiPlayground` | Linux, Windows ([own-files.md](own-files.md)) |

An empty conversation says what to do first. It offers the model to download, with its size and what it is good for.
Where no model runs on the device, it asks for a server's address and model. Questions to try come once somebody can
answer; until then the field is shut and says why. After the first message the model moves under *Model and settings*.

## The microphone

On Linux the text field of every mode has a microphone. Press it, speak and press it again: the words stand in the field.
You can change them. Nothing is sent by itself. After five minutes the microphone stops on its own.

- The first press offers to download the speech model once, 293 MB of OxidANT's
  [`speech.lock`](https://github.com/Kataglyphis/OxidANT/blob/develop/resources/models/speech.lock). The voice never leaves the
  computer, and the recording is deleted once it is written down.
- Recording needs `parecord` and `ffmpeg`, on Debian and Ubuntu the packages `pulseaudio-utils` and `ffmpeg`.
- What is missing is said in one sentence above the field: the model, a program, the microphone or its permission.
- It works without a language model, too. The words can be copied then, but not sent.
- `lib/src/speech/dictation.dart` holds the state, `dictation_controls.dart` the button and the sentence. `test/dictation_test.dart`
  and `test/dictation_page_test.dart` use a made-up recorder and engine. OxidANT's own
  [tests](https://github.com/Kataglyphis/OxidANT/blob/develop/crates/speech/README.md#test) read a real clip.

The old address `/speechToText` leads to the chat.

## Where the answers come from

One choice counts for Chat, Agent and Files (`answer_source.dart`); Files takes only a model on this computer. A model that is merely there does not take its place.
Without a saved choice it is the model on this device where one runs. Elsewhere it is a server. None is preset.

| Source | Platforms | How |
| --- | --- | --- |
| Endpoint | every platform | An OpenAI-compatible server by base URL, model and optional API key, such as OrchestrANT's `orchestrant-serve` |
| Local model | Linux, Windows | A model from OxidANT's `llm.lock`, downloaded in the app ([below](#downloading-a-model)), run in the app's process on the chain's ONNX Runtime GenAI with the CPU, CUDA or DirectML provider |
| Local model | web | ModelANT's Qwen3-0.6B (the default) or SmolLM2-135M web export in the browser's inference worker on ORT Web, WebGPU or CPU ([browser-port.md § *Text AI*](browser-port.md#text-ai)) |

Native builds go through OxidANT's `text_generate`, which streams each piece as it is decoded. The web build asks its
inference worker, for both sources ([an endpoint in the browser](#an-endpoint-in-the-browser)). There a server that
answers whole instead of streaming is shown at once, with a decode rate of 0 and the request's whole time as the time
to the first token. The native local option is offered only where `text_local_available` loads the chain GenAI, which
every desktop package carries. The NVIDIA packages also carry its CUDA half. DirectML needs no further file.

The local source offers OxidANT's `textProviders()`: `cpu`, `cuda` or `dml` for each device that
loads. `inferenceDevices()` probes them once per process, when the settings show. A provider that cannot load is not
offered. A saved one that cannot load gives way to the first that can. The chip above the conversation says who
answers, such as *Qwen3-0.6B on this device*. Its tooltip names the provider (`genai on dml`). That one runs, since
GenAI never falls back.

## Downloading a model

No path is typed (backlog F5). With the local source on Linux and Windows the page lists the models of OxidANT's
`resources/models/llm.lock`, compiled into the core. Qwen3.5-2B comes first, marked as recommended. It
had 103 of 125 questions about a household right, Qwen3-0.6B 77. It needs a download of 1 GB and 2.2 GB of memory.
An answer takes about three times as long. Better answers go before speed here. Qwen3-0.6B stands below it for a small
computer. Both answer in German and French and can call tools. The sizes stand in the app (`modelArchiveBytes`). So the page asks no
server before a download. A test compares them with the lock. The list leaves out the `-web`
export, the same model at a larger size, unless it is there already. It downloads one on click into `<support directory>/models/llm/` (`native_model_store.dart`, `native_model_panel.dart`; the Rust side is
[OxidANT's text.md § *Downloading a model*](https://github.com/Kataglyphis/OxidANT/blob/develop/docs/text.md#downloading-a-model)).

- Progress streams per MiB; *Cancel download* ends it, and nothing is kept. Over a dead connection the core needs up to a minute for
  that, and the page says *Ending the download* until then.
- The core loads one model at a time. While the one for [*Files*](own-files.md#finding-other-words-with-the-same-meaning) comes,
  another waits and says so.
- The archive is checked against the lock's SHA-256 before it is unpacked. A changed byte deletes it and the page
  says *The download arrived damaged and was deleted*. Every `TextModelFailureKind` has its sentence in
  `describeModelFailure`.
- Unpacking goes through a scratch directory and one rename and refuses entries outside the model's directory.
- A model unpacked before, by the app or by the hub's `fetch-data-lock.py`, is found by its stamp and used on load.
  The directory in use is the saved `modelDir`; a message waits until there is one.
- A model in use brings its provider: `dml` for a `-dml` export, and `cpu` again for another model after it. A download
  that ends while another page shows is put in use too.

The web build has no such list: its *Local* source is the browser model the site mirrors, each file checked by
SHA-256 in the worker, and a mismatch is worded the same way ([browser-port.md § *Text AI*](browser-port.md#text-ai)).

## An endpoint in the browser

The web build has no client of its own. An inference worker answers a chat from an endpoint as it runs the
[agent](#agent-mode): one turn of OxidANT's loop, without tools. The page gets the same `piece`, `done` and
`failed` events as from the bridge on native builds. The browser's model has another worker, so a new model or device
leaves a server's answer running.

| Part | What it does |
| --- | --- |
| The hub's `endpoint-generate.mjs` | The request, a streamed or a whole reply, the server's errors, the limits and the figures ([docs-sites.md § *Generating text over an endpoint*](https://github.com/Kataglyphis/ANTfrastructure/blob/develop/docs/docs-sites.md#generating-text-over-an-endpoint)) |
| OxidANT's `text_web` | Thinking split from the answer, a reply without words, the kind and the words of each failure ([text.md § *The browser*](https://github.com/Kataglyphis/OxidANT/blob/develop/docs/text.md#the-browser)) |
| `web/inference/inference_worker.mjs` | Joins the two (`generate` with an `endpoint`), and *Stop* |

- The server must allow the page's origin (CORS).
- The loop comes with the first answer: about 1.5 MB of compressed wasm, which a loaded browser model has fetched
  already. A visitor who only looks at the page does not pay for it.
- An error is shown in the server's own words, small under the sentence of its kind.
- Qwen3 on the device answers the chat without thinking first. Its thinking took half a minute. The app
  puts the model's own switch `/no_think` in front of the question. A server's model thinks as its owner set it.
- Thinking is not the answer. It stands one tap away under it. When a server's chat template opens the `<think>` block
  in the prompt, a stream has shown the text before a lone `</think>` and cannot take it back. The answer follows it.
- A reply without a word is a failure, not an empty bubble. Its message says whether the model spent its budget
  thinking or only thought, and what helps.
- An endpoint that sends nothing for the client's limit fails. The limit starts again with every byte, so a long
  streamed answer is not cut. A server that answers whole sends nothing until the model is done, so there it limits
  the whole answer.
- *Stop* ends the request. The answer keeps the text and the token count it had and is marked as stopped. Chat and
  Agent each have their own. A question stopped while the loop loads never reaches the server.
- A file of the loop that does not arrive fails the answer with a sentence of its own (`MissingPagePart`). The next
  question gets a new worker, since Firefox remembers a failed import as long as its worker lives.

## A language model on a Snapdragon's NPU

The app and ObservANT run the detector on the NPU themselves, but no language model. Qualcomm's
[GenieX](https://github.com/qualcomm/GenieX) does that beside them, as an endpoint on the same computer:

1. `geniex pull ai-hub-models/Qwen3-4B-Instruct-2507:w4a16` downloads 3 GB.
2. `geniex serve` answers on `http://127.0.0.1:18181`.
3. Name this address as the endpoint, and `ai-hub-models/Qwen3-4B-Instruct-2507` as the model. ObservANT's settings for it are
   `llm_base_url` and `llm_model`.

- Take the Instruct model. Asked by ObservANT, it got 25 of the 26 questions of `agent_bench.py` right on a Snapdragon X.
  The plain `Qwen3-4B` got 4 right, and 3 with thinking: it talks about the tools and does not call them.
- A question took 6 s on average and 19 s at most. The answer runs at about 19 tokens per second.
- GenieX also kept three of the eight CPU cores busy, in each power mode that we tried, and took 5.6 GB of memory.
- Only ObservANT was measured. The app asks an endpoint through the same OxidANT code.

## Failures in words

Each failure kind has its sentence in `lib/Pages/AiPlaygroundPage/text_failure.dart`. The page shows it with
the bridge's own message small under it. The switch
is exhaustive, so a kind OxidANT adds fails the build until it has a case. To add one, put the
`aiError…` key into ANThology's three catalogues, since OrchestrANT shows the same sentence. A text of this app alone
goes into `lib/l10n/app_en.arb`, `app_de.arb` and `app_fr.arb`. Run `flutter gen-l10n` in the image and commit the generated Dart.
Then add the case to the switch and to `test/text_failure_test.dart`.

## Saved settings

Every change is saved at once and restored at the next start: a JSON file,
`ai_playground_settings.json`, in the app's support directory on native builds, and the browser's
local storage on the web (`playground_settings_store.dart`). **The API key is never written.**
`PlaygroundSettings.toJson` leaves it out, every store writes only that encoding, and the key lives
in memory until the app closes. The page says above the conversation when
the file cannot be read, with the error in small print, and the choice of a first start applies. It says the same way when
a change cannot be saved. Until the file is read, the page offers nothing.

## Seed, JSON schema and stop strings

Under the temperature the form takes a seed (empty draws a fresh answer each time), a JSON schema
the answer must follow (empty for free text) and stop strings, one per line. An endpoint gets
them as OpenAI's `seed`, `response_format` (`{"type": "json_schema", "json_schema": {"name":
"response", "schema": ..., "strict": true}}`) and `stop`; a field left empty is left out of the request. A schema
that is not a JSON object fails the request with its error. A native local model takes the seed as GenAI's
`random_seed`, the schema through llguidance and the stop strings itself, ending with finish reason `stop`. The chain
builds GenAI with llguidance on Linux and Windows; a GenAI without it answers a schema with
`json_schema is unsupported on this lane`. In the browser, llguidance runs in OxidANT's `kataglyphis_text_web`.

## Using it

Each message is sent with the system prompt and the whole conversation before it. While an answer
runs, the button stops it after its current token, and the answer is marked as stopped. Under each
finished answer the page shows the token count, the time to the first token, the decode rate and, one tap away, the
model's thinking. A picture in an answer is never fetched. Its name and address stand there. A web address opens on a tap. A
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
| `start_camera`, `stop_camera` | Linux, Windows, on the open Live page; else `start_camera` is refused |
| `set_detection_classes`, `set_detection_threshold` | Linux, Windows; a running camera restarts with them |
| `clear_detection_history` | Linux, Windows; OxidANT's `clear_detection_history` |
| `set_esp32_led` | where `esp32Available` |
| `set_observant_settings` | the web: `rotate`, `score`, `name` or `classes` to ObservANT's `/settings` |

Every target has the same names; one that cannot run an act does not offer it. An act runs only after
Approve in the run's list (`AgentRun`); Deny sends the model the reason. ObservANT's refusal is a tool error.
An answered act runs once, however often its button is tapped.

The run uses the chosen source, as the chat does. SmolLM2 cannot call tools. The page then says so and offers
the others. Where no model runs on the device, it asks for another model of the server. `language_models.dart` holds
what the app knows of each model. One it does not know is left to try. Under the question the page names who answers it.

An answer without a tool call gets a note: the model did not look anything up. The note holds for every model.
Qwen3-0.6B makes up the camera's state (TP-W6.13). Qwen3.5-2B looks. In English, German and
French it took the right tool for 12 of 12 questions and orders. For 3 that need none it took none.

The session keeps the run (`BridgeAgentSession.transcript`). The view only shows it. So the run goes on while the chat
shows. A question still open waits for its answer.

## Tests

`test/ai_playground_test.dart` drives the controller and the view with a fake backend: streaming,
the figures, the conversation history, waiting and stopping, a failure's sentence and reason, and a reply of only
white space. It also checks that the bridge client hands the settings to a mocked Rust core.

An endpoint in the browser: `test/browser_text_test.dart` checks that the settings reach the worker without a loaded
model, and that each failure name finds its kind. `test/text_engine_web_test.dart` checks the step and the figures
against a small worker in Chrome. The web lane's `scripts/linux/tests/test-web-endpoint-stream.js` runs the built
worker against a fake server of another origin: [browser-port.md § *Tests*](browser-port.md#tests). The request, both
reply forms, the limits and every refusal are the hub's tests (`test-endpoint-generate.sh`), the split of the thinking
and a reply without words OxidANT's. No test talks to a real server.

`test/ai_playground_settings_test.dart` saves settings with a planted API key, reads every byte
under the store's directory and finds no trace of it, then restores the rest in a second controller,
as a restart does. It also covers a broken file, a store that cannot write, the default store through
the mocked support directory and the seed, schema and stop fields.

`test/agent_mode_test.dart` maps every bridge event, runs an approved act once and before its result, never a denied
one, refuses bad arguments, names what the chosen source lacks, and drives the panel to Approve, also after a look at the
chat. It also checks the ObservANT act. The note on an answer without a tool call is checked in each language.
`test/browser_text_test.dart` covers the browser bridge and the picker. `test/text_engine_web_test.dart` covers the
worker's agent steps in Chrome. browser-port.md § Tests runs the loop on the tiny model.
`integration_test/agent_test.dart` runs OxidANT's loop in the built app (Linux under Xvfb, both Windows lanes in
`desktop_test.dart`): a scripted loopback endpoint calls `webcam_status`, `set_detection_threshold` and
`clear_detection_history` in that order; the read is answered in Rust, the first act approved and applied, the
second denied and never run, and each turn sends the results before it. A reordered script fails it. The tiny model,
forced to `webcam_status`, calls it each step until the step budget ends the run.

`test/native_model_panel_test.dart` drives the download panel against a mocked core: the catalog with its sizes,
progress, the model put in use, a failed SHA-256 check, cancel, a model found on load, a sentence for every
failure kind, and what a phone shows of it. It also drives the first start with and without a local model, a saved choice, the provider of a DirectML
model, and the agent on the chosen server and on a model without tools.

`integration_test/text_generate_test.dart` runs on the Linux lanes in the built app, under Xvfb, and on both
Windows lanes (`desktop_test.dart`), against the chain GenAI through OxidANT's bridge. The lane writes the hub's tiny
GenAI model (`tiny-genai-model.py`) and names a download root (`KATAGLYPHIS_LLM_MODEL_ROOT`). The test packs the
tiny model as a `.tgz`, serves it from loopback with one byte changed (refused as `hashMismatch`, nothing left) and
whole (unpacked, decodes `defg`). Then the page's own store downloads SmolLM2-135M from the catalog's GitHub URL,
and its answer to "What is the capital of France?" must contain `Paris`. Greedy decoding of `abc` must give exactly
`defg`. A third test points the Assistant at a
recording loopback server and checks that the request body carries `seed`, `response_format` and
`stop`. An unset model directory fails the test rather than skipping it.

The browser's model: `test/browser_text_test.dart` drives the page against a fake engine (plan on
sight, load on click, streaming, stop, refusals), and `test/text_engine_web_test.dart` runs the worker
binding in Chrome. The web lane then runs `scripts/linux/tests/test-web-text-generation.sh` on the
built app: [browser-port.md § *Tests*](browser-port.md#tests).
