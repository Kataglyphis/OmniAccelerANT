# Changelog

Versions follow `version:` in `pubspec.yaml`; `msix_config.msix_version` carries
the same three numbers with a fourth field of 0 (AGENTS.md § 4).

## Unreleased

### 2027-01-02 — scanned pages are read, and a better language model to choose

- *Files* has the switch **Also read scanned pages** on every Linux and Windows computer. It says how many of your pages are only
  pictures and how long the reading takes, and it offers a download of 73 MB. After that, questions find what stands on them.
- **Qwen3.5-2B** is the recommended language model on Linux and Windows now. It gave 103 of 125 right answers about a made-up
  household, Qwen3-0.6B 77. It needs 1 GB to download and 2.2 GB of memory, and an answer takes about three times as long. The
  smaller one stays in the list, and a model that you use already stays in use.
- An answer may be four times as long now before the app cuts it off, except in the browser. If you saved your settings,
  *Model and settings* keeps your limit.
- The agent looks things up with it: it took the right tool for 12 of 12 questions and orders in English, German and French.

## 2.7.0+11 — 2027-01-02

### 2027-01-01 — finding other words with the same meaning, without Ollama

- *Files* has the switch **Also find other words with the same meaning** on every Linux and Windows computer now. Turned on, it
  offers a download of 283 MB and says how long the preparing takes. You can cancel it, and it goes on when you change the page.
  On a disk with too little room it does not begin.
- Then the app prepares your files in the background and says how far it is. Questions work meanwhile.
- Turned off, the switch stops at once and keeps the download. **Delete the model** frees the room again.
- A lost connection, a full disk, a damaged download and a model that does not start each have a sentence and a way on.
- If Ollama does this for you, it stays that way until you turn the switch off and on again. Then the app prepares all files anew.
- Preparing that you ended can go on: the page has a button for it now.
- An answer that comes before the preparing began says so. It said that the search by meaning did not answer.
- A second download waits for the first one and says so. Its cancel no longer ends the other one.
- A folder that you add while the app prepares is read at once, and one that you remove is erased at once. Then the preparing goes
  on and counts from where it was. Until now both waited for its end, which may take hours.
- **Cancel download** shows at once that it works, also without a connection. An app that was closed in the middle of a download
  deletes at a later start what was left of it.

### 2027-01-02 — the packages for NVIDIA were not checked on a card

- The two packages for AMD are checked on a card before this version goes out. The two for NVIDIA passed the check on a clean host
  only.

### 2027-01-02 — the Camera page shows your camera after one press

- **Webcam** is chosen from the start, and **Start** looks for your camera and shows it. Until now *Test pattern* was chosen, and
  *Start* and *Stop* stood below the picture, out of sight in a window of the usual size.
- The picture fits the window. Before the first one the field says what to do.
- A camera that only a driver made up, such as AMD's *Privacy View*, is no longer the first choice.
- What the model finds has its name in German and French too, and so has every notice of the page.

### 2027-01-02 — the Camera page in your language

- The model's path, the choice *Automatic*, the button that looks for cameras, and the three sources on Android are in German and
  French too.

### 2026-12-31 — the line behind an answer in *Files*, and an honest "not certain"

- When an answer ends, the lines it comes from are marked in its sources. You see them at once, also if they stand far down in a
  long text, and **Show more** opens the text at the marked line. A screen reader says where a mark begins and ends.
- If the app is not certain, it takes the answer back. It says that it did not find it for certain, why, and shows the files that
  fit best. It does not notice every wrong answer, so compare it with the marked line.
- The marks move nothing: what you read or opened stays in its place. If you read the end of a long answer that the app takes
  back, the page returns to its beginning, where the reason stands. A screen reader reads that reason out.
- The reasons say no more than the app knows: it checked the passages the model read, not the whole files.
- A marked line stays in view in bold letters too.
- With large text a short source has **Show more** too. Its end was cut off without a way to read it.
- If the model says nothing at all, the page says that. With one short source it blamed the length of your question.

### 2026-12-31 — names, numbers and the last folder in *Files*

- An answer shows the name of a file as it is. `1. Reminder.pdf` became a numbered list, and `_old_.pdf` lost its signs. A name
  in Arabic or Hebrew letters no longer mixes with the figures beside it, and a hidden sign in a name cannot make a program
  look like a document.
- A number in an answer leads to its file as often as you press it. The mark stays with that file when better sources come.
- With the last folder its conversation goes too, and an answer that the app is still writing ends.
- Once you have chosen a language model, an answer that needed one tells you to ask again, and no longer to choose one.
- **Look for new files** says so if there is nothing new to read.

### 2026-12-31 — *Files* goes on after its first search

- *How many invoices are from 2024?* and *Which invoices do we have?* get a number or a list with the names. That works before you
  have a language model.
- If a question names a folder or a year, or asks for the last bill, the app looks there or puts the newest first. A small line
  under the answer says what it did.
- *And in 2023?* and *And before that?* follow up to four questions back. An answer that you stopped, or that failed, does not
  confuse the next question.
- Files that fit by their name but were not read are named with the reason.
- Text that you opened under a source stays open, and in its place, when the app finds better sources.

### 2026-12-31 — what the first trial of *Files* on Windows found

- **Read now** stands right below the name of the folder. With many kinds of files it was below the window that the app opens
  with. The warning that the room is too small comes before it, and the folders to leave out come right after it.
- **Open** works on Windows for a file in a folder with a # in its name. If the folder is away, the page says that, and not only
  that the file did not open.
- After a reading one line says how many files the app left out. It opens to the reasons.
- When you remove a folder, the page says that the app is erasing what it read there. **Read now** on another one does not wait
  for that to end.
- A folder that is still being added shows so when you close and open *Your folders*, and so does the reason if it is refused.
- **Look for new files** takes you to the top of the page, where the app says what came of it.
- Choosing a folder twice says that it is one of yours already.
- The download of a language model says when it unpacks the model. The full bar stood still for 10 to 15 seconds.

### 2026-12-31 — the web app in Safari

- A page says [what runs in Safari](docs/source/safari.md) on a Mac, an iPhone or an iPad, what was tested, and how to check
  the rest. The README links it.

### 2026-12-31 — sqlite3 3.9.5

- `sqlite3` 3.9.5 with the hub's web build, and the hub at its develop of 31 December.

### 2026-12-30 — the text field of the Assistant stays in view

- The text field stands above the footer in every language and text size, also under a notice. In French the footer of a
  window 1280 pixels wide has two lines, and half of the field was below it until you scrolled. A low window still scrolls while
  the app reads your files if the text is larger, or in French if a folder is away as well.
- The card about the reading has its buttons beside its words, so the conversation has more room.
- A notice that comes while you type leaves the field its focus. In a low window a long one scrolls above the field.
- In a low window the agent's question no longer runs into the text field.

### 2026-12-30 — a microphone in the text field, instead of *Dictation*

- Chat, Agent and *Files* have a microphone in the text field on Linux. You press it, speak and press again. The words stand in
  the field, where you can change them before you send them. The mode *Dictation* is gone, and its address leads to the chat.
- The app downloads the speech model itself when you ask for it, 293 MB once. Until now you had to fetch three files by hand.
- A clip without speech says that there was nothing to understand. The speech model made up a word for a muted microphone.
- A text that you have begun stays in the field when you change the mode, on every platform.

### 2026-12-30 — the Assistant answers from your own files

- *Files* is a new mode of the Assistant on Linux and Windows. You choose a folder, the app counts what is in it, and after your
  yes it reads the documents. Then you ask. The files that fit come first, the answer after them, and each number in the
  answer leads to its file ([own-files.md](docs/source/own-files.md)).
- Everything stays on this computer. A model on another one is refused, and the page offers one to download.
- The reading can be paused or ended. It goes on after a restart of the app, and closing the window loses nothing.
- A file whose name fits the question comes up as well, not only one whose text fits.

### 2027-01-01 — one job for the small checks

- Python, PowerShell, the lockfile audit, the Renovate entry point and the submodule pins run in the lint job. Each had
  a runner of its own for a check of seconds. `powershell-quality.yml` keeps cargokit's one script and runs only when it changes. `security-audit.yml` keeps its weekly report.
- A pull request of the owner skips the x64 build when a signed local run proved the same files.
- Each change writes its changelog entry as a file in `changelog.d/`, so pull requests no longer conflict in this file.

### 2027-01-01 — the GPU packages build again

- The GPU packages' first check looked for OxidANT's plugin table in its old folder, so no GPU package was built. It now
  reads `crates/ort`. Every script suite run repeats the check on the pinned submodules, so the next move fails at once.

## 2.6.0+10 — 2026-12-30

### 2026-12-30 — the GPU packages of this version were not checked on a card

- The four packages for NVIDIA and AMD passed the check on a clean host only. What runs on the card is that of 2.5.0, which was
  checked on both cards: the same ONNX Runtime and the same models. The processor does what is new, such as dropping double
  boxes.

### 2026-12-30 — the Android app needs Android 14

- The app installs on Android 14 and newer. An older phone keeps the version it has and gets no newer one. The download page
  says so, too.
- The library in the app that finds things in a picture is built for Android 14. Android 12 and older cannot load it, as it
  needs a function that they lack. The app installed from Android 8 on and did not say so.

### 2026-12-30 — the licence list names the source of what ships

- The list named the source of ONNX Runtime 1.32.0 and of a later GenAI commit. The packages hold 1.31.1 and 0.19.0, and the
  list says so now, with the versions of Eigen and UniLib in them. Both are under the Mozilla licence.
- The addresses of GStreamer's patches and of Ubuntu's C library were those of a later state, too. They name what the
  packages hold now, the packages for NVIDIA and AMD included.
- The lane that builds a package compares the versions with its image or with the package. Another one stops it until the
  list follows.

### 2026-12-30 — an answer that the agent did not look up says so

- When the agent answers without calling a tool, a note stands below the answer: the model did not look anything up, and the
  answer may be made up. Qwen3-0.6B said that the camera is running where there was none. The note holds for every model.
- The line about Qwen3-0.6B says that it is small and often wrong. It promised to work for the agent.

### 2026-12-29 — the Assistant recommends a model that speaks your language

- Qwen3-0.6B stands first in the list of models and is marked as recommended, on Linux, Windows and in the browser, where it
  is the default now. SmolLM2 stood first and answers in English only. A saved choice stays.
- Qwen3 answers the chat without thinking first. The thinking took most of the 256 tokens, so an answer came late and was
  often cut off.
- The questions to try in the chat and with the agent are in the page's language. They were English everywhere.
- Opening the Assistant asks no server for the size of its models. The sizes stand in the app.
- The chip on the photo page says *DEIM-D-FINE-N on this device*. It said `ort on cpu · deim_dfine_n_coco.onnx`, which is its
  tooltip now.
- The sentence about a version that cannot run a model itself says "server", as the settings do. The chat's tokens per
  second have a decimal comma in German and French.

### 2026-12-29 — one box per animal, and plainer words in the Assistant

- The example photo shows two boxes for its two cats, not five. OxidANT drops a box that overlaps a better one of its kind
  by more than half, in the app, in the browser and in ObservANT. Its pin moves for it.
- The chip above the conversation says who answers, such as *Qwen3-0.6B on this device*. It said `genai on cpu`, which is
  its tooltip now.
- Settings that cannot be read or saved are told in the page's language. A German sentence blamed the model and went on in
  English.
- An agent whose server has a model without tools asks for another model of that server. It asked for an address, which
  was there.
- The web lane's Chrome tests compile again. The error report's file pulled in `dart:ffi`, which Chrome does not have, and
  one such import stops every test. The suite `test-chrome-test-imports.sh` finds that now, before a browser starts.

### 2026-12-29 — the Assistant and the start window after a second look

- The German texts say "du" everywhere, with ANThology's legal pages. A test in both repositories finds a "Sie".
- The settings take only a server address the start screen would take. They kept any text, even one with a password, and
  opened the chat for it.
- The result of an act that ends after the agent gave up on it is dropped. The next call could have the same number and
  took it for its own.
- A failed download says what to do, with the reason in small print, above the models: a phone hid it behind the message
  field. A list of models that cannot be read says so and is read again on the next visit.
- *This device*, chosen in the settings, takes the model that is there at once.
- On a phone a model's note has the whole width and no question to try is cut off. During a download the message field
  says that the model is still loading.
- The start window's technical details also hide folders with brackets or an apostrophe in their names.

### 2026-12-29 — the app says why it does not start, and notes its errors

- Without its Rust library, or with a damaged one, the desktop and Android app shows a window: what is wrong, that a new
  installation helps, and a button that copies the technical details. The window used to stay empty.
- *About me* has an *Error report*: the uncaught errors on this device, to copy or delete
  ([what it holds](docs/source/install.md#when-something-goes-wrong)). It never holds an error's own message, which can quote a
  question, a file name or a key. The web app keeps nothing.
- The pin of ANThology brings `CopyTextButton` with words on it and the new Flet panels.

### 2026-12-29 — the Assistant works at the first tap

- A new installation offers the model on this device, with its size, its progress and then questions to try. It used to
  start with a server address nobody has. Where no model runs, as on Android, the empty chat asks for a server. A saved
  choice stays.
- One choice of who answers counts for Chat and Agent. The agent took Qwen3-0.6B once it was installed, even with a server
  chosen. With a model that cannot call tools it now says so and offers one that can.
- The agent's run survives a look at the chat. Coming back used to end in an error, and the run was lost. A second tap on
  *Approve* no longer runs the act again.
- A model for the graphics card (DirectML) now runs there. Picking one kept the CPU, where it does not load.
- A picture in a model's answer is never fetched: it shows as its address, a link for a web address. Fetching it could
  have carried the conversation to a stranger's server.

### 2026-12-29 — The app speaks French

- Every text of the app has a French version, and the language button offers it. A French system starts in French. So do
  the notices of an old browser and an in-app browser, and the Linux packages' names and descriptions. The loading page's
  message and the cookie notice come in French from ANTfrastructure's shared web scripts.
- The class names and the texts shared with OrchestrANT are French in ANThology. The legal pages stay German and English:
  a French visitor reads the English ones, as on the website.
- The German cookie notice says "du" now, no longer "Sie".
- ObservANT's `/ask` takes only `de` and `en`, so the camera's model gets no language with a French question.

### 2026-12-29 — shared texts, boxes, bars and the board's panel come from ANThology

- 94 texts that OrchestrANT shows too moved to ANThology's catalogue. `l10n.shared` reads them in the app's language.
- The detection boxes, the photo page's card, the profiling bars and the ESP32-S3 panel are ANThology's now, with their
  tests. The app keeps the camera, the detector and the link to the board. The pages look as before.
- The German class names no longer wait for the Rust core, and a screen reader hears them on a German page too.

### 2026-12-29 — the figures and the page heading come from ANThology

- The profiling page's chart, tiles, cards and colours and the heading over a group's pages are ANThology's now, with
  their tests, so OrchestrANT's Flet window draws the same ones. The pages look as before.

### 2026-12-29 — a release is built once

- `release.yml` with `candidate=true` builds a release on `develop` and keeps its files. `main` then publishes them for
  exactly that commit and builds nothing again ([release steps](docs/source/project-operations.md#release-hygiene)).
- The candidate also builds the docs site with `/app/`, and `release.yml` puts that one online once the release is out
  ([Hosting](docs/source/browser-port.md#hosting)). `docs.yml` waited on `main` for a web lane that a candidate leaves out,
  so `/app/` would have stayed old.

### 2026-12-28 — capability-driven quality reports

- The ANTfrastructure pin moves to `7e87d09b3` and the report caller selects `quality-report-mode: auto` for declared
  remote artifacts. Hosted CI needs the compatible hub workflow on `develop` first.

### 2026-12-28 — shared update checks

- ANThology owns the generic checker. Omni keeps `appVersion` and its release page in a local facade. The app
  injects the checker and follows its saved opt-out; native About retries errors on revisits, browser builds never
  ask, and tests use fake fetchers.

## 2.5.1+9 — 2026-12-28

### 2026-12-28 — the GPU packages of this version were not checked on a card

- The four packages for NVIDIA and AMD passed the check on a clean host only. Their GPU code is that of 2.5.0, which was
  checked on both cards.

### 2026-12-28 — one entry for each thing you want to do

- *Camera* holds *Live*, *Photo* and *Settings*. *Photo* was *Images* among the AI pages, *Settings* the old *Camera* page, and
  *Live* was *Stream*. A page shows only where it runs, as before.
- *Assistant* holds *Chat*, *Agent* and *Dictation*, which was *Speech*. *Device* is now *Devices*.
- The blog is no longer in the app. It is on [jonasheinle.de](https://jonasheinle.de/#/landingPage), and *About me* links to it.
- Old addresses work. Those of the blog lead to *About me*.
- The command palette has one command for each of these pages and still finds them by their old names.

### 2026-12-28 — ObservANT's nightly update installs again

- The update of 2.5.0 stopped halfway: systemd starts it without a `HOME`, which the package's setup asked for. It now needs
  none.
- An update that does not install puts the version before back and skips that release. While apt holds dpkg's lock, the next
  night tries again.
- A half installed package is finished instead of being called up to date.

### 2026-12-27 — a language model on a Snapdragon's NPU

- The guide shows how ObservANT and the app ask Qwen3 4B on the NPU, through Qualcomm's GenieX as an endpoint. The Instruct model
  answered 25 of 26 questions right on a Snapdragon X, the plain one 4.

## 2.5.0+8 — 2026-12-27

### 2026-12-27 — the NPU of a Snapdragon

- The Windows arm64 packages of the app and of ObservANT run the detector on a Snapdragon's NPU: device `qnn`. On a Snapdragon X
  one picture takes 22 ms there, against 34 ms on the CPU and 55 ms on DirectML. `auto` finds the fastest by itself.
- The arm64 app now carries its own `DirectML.dll`. It had relied on the copy in Windows.

### 2026-12-27 — all four GPU packages pass with the agent

- A rehearsal of the card test, without receipts: Windows and Linux NVIDIA on an RTX 2080, Windows and Linux AMD on an RX 9070 XT.
  Every package format passes. Qwen3 calls the tool and its act on CUDA and on DirectML; under MIGraphX the agent runs on the CPU.
- The test of the Windows AMD package now runs in its default folder, through the ANTfrastructure pin. A font lay too deep there
  for Windows Installer.
- `agent_bench.py` names the right one of two days first once and second once. Before, the day of the run decided, and a model
  that always names the first could get both right.
- The agent answers in its last turn, through the OxidANT pin. LFM2.5 had used up its turns on tool calls in 7 of 26 questions.

### 2026-12-27 — Qwen3 loads on DirectML

- The Windows app offers release 2 of `qwen3_0_6b-dml`, through the OxidANT pin. Release 1 loaded on no graphics card. The
  download grows from 310 to 526 MB. An installed release 1 no longer counts, and the app offers the download again.
- The card test for the Windows NVIDIA package looks for CUDA before the download, through the ANTfrastructure pin.

### 2026-12-27 — newer dependencies, and gersemi formats the CMake files

- The pins move to the current `develop` of ANTfrastructure, OxidANT and ANThology and to the newest owner details. OxidANT
  brings DEIM-D-FINE-M as a detector on request and the lists of native libraries in its packages.
- gersemi replaces cmake-format, whose last release is from 2020. Linux and Windows call the hub's check. 16 of the 18 CMake
  files are formatted anew, and only whitespace changed.

### 2026-12-27 — the card test runs the agent on a downloaded model

- `omni_accelerant --agent-check MODELS PROVIDER REPORT` downloads Qwen3-0.6B from the catalog, or finds it in the folder
  MODELS. The model must call `get_weather` for Paris, and its agent must set the detection threshold through an approved act.
- The hand run for a GPU package does this in every format, and `gpu_hand_results.py` (schema 2) wants it on the GPU.
  Linux AMD runs it on the CPU: MIGraphX compiles Qwen3 anew for each token, about 18 s each on an RX 9070 XT.
- Found on the way: `qwen3_0_6b-dml` release 1, which the Windows app offers, loads on no graphics card. ModelANT has the fix;
  a Windows AMD receipt needs its release 2 in OxidANT's `llm.lock`.

### 2026-12-27 — The same badges as every repository

- The badges follow the hub's one set: the same names in the same order in every repository, and the rest behind
  `All workflows`. A badge turns red only for a run on the default branch.

### Changed (2026-12-26, no second build after a merge)

- A push to `develop` skips its Linux x64 build when the merged pull request was green with exactly the same files. The
  nightly run and a release always build.

### 2026-12-26 — the support matrix counts the card receipts of 2.4.0

- The NVIDIA and AMD packages count as released in the README. Their receipts come from an RTX 2080 and an RX 9070 XT.
- The matrix says `yes` for structured output on all four GPU packages, and for the device choice on the two Windows ones.

### 2026-12-24 — the K3's agent answers all 26 questions

- **ObservANT's agent looks everything up.** OxidANT #190 gives the model no summary of the last days any more. On the K3
  Qwen3 4B answers 26 of 26 questions, 19 before. `docs/source/data/k3-llm-agent-lookup.csv` has every answer, and
  [the page](docs/source/k3-benchmarks.md#the-agent-that-looks-everything-up), the slides and the video script show it.
- `k3-observant.sh` builds this checkout's ObservANT for a riscv64 board on a PC and puts it beside the installed one.
- `k3-agent.sh` asks all three models with one command. `BENCH_LOG` invents another visit log, to compare two agents on
  more than one.

### 2026-12-25 — the GPU receipts use the hub's flow

- `.github/gpu-packages.json` names our four GPU packages and the check of each. The hub has the rest for all
  repositories: the matrix, the clean-host jobs, the command for a hand run, the receipt and the promotion.
- One command checks a package on your GPU, on Linux and on Windows: `gpu_hand_run.py RUN VARIANT`
  ([GPU receipts](docs/source/gpu-packages.md#gpu-receipts)). Our two commands and their five helpers are gone.
- The hub's checks also replace our own of the GPU image and of the ONNX Runtime that a package loads.
- The option for two calls in one run is `invocation-scope` now, not `caller-scope`. `verify-gpu` is gone: each
  candidate has its receipts.
- The hub runs the commands of our clean-host job with stand-ins, in place of our own test. The first job also asks
  whether the pinned hub has what we call. Both lists are in `.github/gpu-packages.json`.
- AMD under WSL works as in 2.3.0, now through the hub's command. The two rehearsal scripts start it too. Their
  `--selection` is gone, because the variant names the package. `--copy-cuda` fetches the libraries for a first NVIDIA run
  under WSL.

### 2026-12-25 — a failed Renovate run leaves no token behind

- `Invoke-Renovate.ps1` removes the file with GitHub's token also when the container cannot start.

### 2026-12-25 — the packages name the source of their GNU and Mozilla code

- For a library or crate under a GNU or Mozilla license, such as GStreamer, glibc and serialport, the inventory gives the
  source of exactly the shipped version. Before, it gave the project's address. Its check fails without that address.
- The app's licences page shows the source of every native library and crate.
- The browser app names the source of its gstwebrtc-api at gst-plugins-rs 0.14.4, whose files the shipped source map holds.
  Before, it named the main branch, which has changed since.

### 2026-12-25 — native licences come from the hub's one catalogue

- The name, licence, holders and texts of 48 native libraries come from ANTfrastructure's licence catalogue, which reads
  the files of the shipped version. The native table gives only ids and file names, and 50 copied texts are gone.
- The app's licences page names a library's copyright holders, and which part of it has which licence.
- GStreamer, GLib, LAME, libnice, libpsl, libmicrodns, libv4l, PCRE2, glibc, WebRTC audio processing and AMD's provider
  plugin now list the licences of their parts. ORC is BSD-2-Clause only, and libiconv LGPL-2.0-or-later.
- The packages ship DirectML's two Microsoft texts. The web list takes four of its texts from the catalogue.

### 2026-12-25 — the hub packs GStreamer and starts the local lanes

- **The Raspberry Pi bundle carries the same GStreamer plugins as the ObservANT packages.** It lacked `srtp` and `rsrtp`,
  which a stream needs, `rawparse`, which the Pi's camera needs, and the modules that NSS loads by itself.
- Both Linux bundles of ObservANT take the plugins, the scanner, NSS and the launcher's variables from ANTfrastructure's
  `gstreamer-bundle.sh`. A missing NSS module now stops the packaging. A host's `GST_PLUGIN_PATH_1_0`,
  `GST_PLUGIN_SCANNER_1_0` and `GST_REGISTRY_1_0` no longer win over the bundle's own GStreamer.
- ObservANT for Windows takes the VC++ runtime from Visual Studio's redist, no longer from the container's System32.
- `Invoke-LinuxLane.ps1` runs what the lane's workflow file says, through ANTfrastructure's container runner, and stops at
  whatever it cannot read there. The second list of arguments is gone, and `-CheckParity` with it.
- The web lane runs without `--privileged`, as in CI. A parameter that the driver does not know or a lane has no flag for
  is refused; an unknown one was ignored, and the whole lane started. `-Docs` is one of these for the web and Android lanes.
- The licence table knows `libnsl.so.1`, which ANTfrastructure's launcher now brings with the bundled glibc. A test compares
  the table with ANTfrastructure's list of glibc's libraries.
- `Get-DetectorModelFile.ps1` reads the model lock through ANTfrastructure's `WindowsDataLock.Common`.

### 2026-12-25 — both MSIs come from the family's one WiX source

- The app and ObservANT are packed from ANTfrastructure's MSI source with its `WindowsAppFolder.Common`. What only
  ObservANT has is in `scripts/windows/observant/observant-extras.wxi`. A new MSI replaces an installed copy as before.
- `License.rtf` beside the program is made from `LICENSE`. Its words about the detection model moved to the model's entry
  on the licences page.
- `Test-MsiUpgrade.ps1` finds the released MSI with ANTfrastructure's `Get-ReleasedMsi`.

### 2026-12-25 — the detector's benchmark takes its length from the hub

- `quality-report.toml` reads the number of runs from `QUALITY_PERF_DETECTOR_RUNS`, which the hub's report sets from
  `perf-host.json`. It is 30 as before, now for every repository.

### 2026-12-25 — one proof for the chain's ONNX Runtime

- The Linux build asks the hub's `ChainOnnxRuntime.cmake` whether ONNX Runtime and GenAI are the family's own build,
  and where AMD's plugin module is. It carried its own copy of all three.
- The proof is now a whole source path in the library, not only the folder. The image's libraries hold one.

### 2026-12-25 — the APK takes its Android SDK from the hub

- `android/build.gradle.kts` applies ANTfrastructure's `image-sdk.gradle`, which puts every module on the compile SDK,
  build tools, NDK and CMake the image ships. The five values were typed here and had to follow the image by hand.

### 2026-12-25 — every detection starts at 0.25

- The browser's camera and the Images page showed a box from a score of 0.4 on, all other cameras from 0.25. Now they
  start at 0.25 too and show more boxes. A threshold that the browser has saved stays as it is.
- The number stands in OxidANT alone. Natively the Rust core names it, and the web build writes it into the app.

### 2026-12-25 — the browser's Chat asks a server through the worker

- In the browser the Chat now reaches a server as the Agent does: in the inference worker, with the hub's client and
  OxidANT's loop. The app's own Dart client is gone. Words, Stop, figures and limits stay as they were.
- A failure shows what to do, with the server's own words under it, as in the desktop app. The model's thinking is one
  tap away under the answer, and a stopped answer keeps its token count.
- Top-P and Top-K reach the server. The form offered them, but the browser never sent them.
- An empty model name, an address without `http://` or `https://` and zero new tokens are refused before anything is
  sent.
- Two rare answers are now failures: one that ends without a finish reason, and a whole one of more than 1 MiB.
- The first answer from a server fetches about 1.5 MB once, the loop's wasm. If a file of it does not arrive, the page
  says so, and the next question tries again.

### 2026-12-25 — OxidANT alone decides what a package runs on

- A GPU package's device is one build value now, `KATAGLYPHIS_PACKAGE_ORT_DEVICE`. `rust_builder` hands it to Cargo on
  Linux and Windows, and OxidANT holds the rule. The app had it in C++ twice, in `runtime_paths.cc` and `ort_device.h`.
- A device from another package no longer ends the app. Its window names the setting and what the package takes, on both
  systems. Linux wrote a line to the terminal, and Windows showed a box without the reason.
- OxidANT also finds the bundle's model, ONNX Runtime and GStreamer plugins itself. A browser that the app opens no longer
  inherits the first two paths. It gets GStreamer's only after a camera was used.
- The checks of a finished GPU package start it without naming a device. One that lost its provider on the way through
  the build fails now; before, it would have run on the CPU unnoticed.
- The check of `ONNXRUNTIME_ROOT` is gone: nothing in the app compiles against ONNX Runtime since AccelerANTgine left.

### 2026-12-25 — what the website has too comes from ANThology

- The three blog posts and their archive, the start-up settings, the fallback fonts' licence, the retried load and the
  link opener are ANThology's now, with their tests. `blog_settings.json` only names the posts to show.
- So are the frame-time run with its driver, the test for square corners and the check that every file named in the settings
  exists (`anthology_test_support`). `settings_asset_paths_test.dart` is gone with it.
- The archive's text reads "Use it for your own projects." It had "you own".

### 2026-12-25 — more from the hub

- `quality-report.toml`'s `[lint-gates]` table holds the lint gates' flags. The hooks, `linux-x64.yml` and
  `run-lint-gates.sh` read them there, so they no longer have to match by hand.
- Seven steps that read the hub's Python version themselves are the hub's `setup-pinned-python` now, and the Pester job
  on Linux is the hub's. The labels of three README badges come from the hub's script.
- `.github/actionlint.yaml` and `.github/FUNDING.yml` are gone. The hub's lint names the same two labels, and the
  account's `.github` repository gives every repository the sponsor button.

### 2026-12-25 — one frame store for the picture on Windows and Linux

- Windows shows a camera frame without copying it a second time, as Linux does. A 720p frame costs about 0.35 ms instead
  of 1.0 ms (median of eleven runs on a Ryzen 9 9950X).
- Without the memory for a frame, Windows answers `KNT_COPY_FAILED`, and `create` answers `create_failed`. Before, a C++
  exception left the C function that Rust calls.
- `shared/frame_store.h` holds the store, the push targets and the body of `knt_push_frame` for both plugins. Its own
  tests run in both plugins' test programs.

### 2026-12-25 — the prototype that checked GPU evidence is gone

- `verify-gpu-profile-evidence.py` checked what the self-hosted GPU jobs uploaded. Those jobs are gone, and only its own
  test still started it. The packages are proven by the [owner's receipts](docs/source/gpu-packages.md).
- Its test and the evidence steps of `gpu-profile-metadata.py` went with it.

### 2026-12-25 — the website's lists leave the app

- Four CSV lists of books, films, games and quotations, an old README of BeschleunigerBallett and eleven texts for the
  website's pages are gone. Nothing in the app read them, but every package carried them.

### 2026-12-25 — the K3's accuracy numbers name their resize

- `camera-performance.md` says that the benchmark scales with a bilinear filter, while the shipped detector takes the
  nearest pixel. The numbers compare the K3's cores; the packages' own accuracy is not measured.

### 2026-12-25 — the Windows lanes install the WiX that the image has

- The x64, arm64 and GPU lanes take WiX and its UI extension from the hub's `versions.env`, now 7.0.1. They typed 7.0.0.
- The hub's `Install-Wix.ps1` holds the step for all three. It stops when the pin is not a WiX 7, whose EULA alone was accepted.

### 2026-12-25 — a Windows package never lacks a GStreamer plugin

- The x64 build stops when GStreamer, its plugin folder or one of the app's ten plugins is missing, as the arm64 build
  did. Before, it skipped a missing plugin without a word, and the app would have found no camera.
- Both builds copy them with `WindowsCapturePlugins.Common.psm1`, which holds the one list.

### 2026-12-25 — Renovate's report runs on Linux again

- `scripts/linux/renovate-local.sh` is the hub's own wrapper now. The old one did not name the repository, so the report
  stopped with "consumer root required" and `--apply` had no root. `Invoke-Renovate.ps1` calls the same script. It takes
  no root as argument any more.

## 2.4.0+7 — 2026-12-26

### 2026-12-26 — The fastest device, by measurement

- `auto` times each device once and keeps the fastest, so a slow graphics card no longer beats a fast CPU. The AMD packages
  for Linux keep the compiled model: on an RX 9070 XT the first start takes 473 s and the next one 2.6 s (OxidANT 21238879).

### 2026-12-26 — A long first start says so

- While the model loads, the camera page says that it is being prepared, not that frames are missing. On an AMD card under
  Linux the first start compiles the model for minutes.

### 2026-12-26 — A release sends itself to winget

- `winget.yml` writes the manifests of both programs after a release and opens their pull requests at winget-pkgs. It stays off
  until `WINGET_SUBMIT` and the token are set: `docs/source/windows-builds.md` § *winget*.

### 2026-12-26 — An apt repository on the release page

- Each release carries signed apt lists, so `apt upgrade` brings the app and ObservANT to Debian, Ubuntu and Raspberry Pi
  OS: `docs/source/install.md` § *With apt*. The key is the GitHub secret `APT_SIGNING_KEY`.

### 2026-12-26 — The text check also asks for structured output

- `--text-check` decodes the tiny model once more within a schema that allows one answer. A graphics card package that leaves
  the schema gets no receipt.

### 2026-12-26 — The support matrix counts the card receipts

- The four graphics card columns show what the receipts of 2.3.0 prove: camera, detector, still image and text decode. The
  backlog drops the rows which that release closed.

### 2026-12-26 — The app says when a new version is out

- The About page names the app's version. When GitHub has a newer release, it offers the download page. A switch turns the
  question off, and the choice is kept. The browser build never asks.

### 2026-12-26 — ObservANT answers about many visits faster

- The agent reads one line per day instead of one object per visit. On a K3 the question about the last 30 days takes Qwen3
  4B 15 s instead of 33 s, with all 26 answers still right (OxidANT 6f2a2772).

### 2026-12-26 — winget manifests from a release

- `scripts/windows/New-WingetManifest.ps1` writes and validates them for both programs. How to send them:
  `docs/source/windows-builds.md` § *winget*.

### 2026-12-26 — the K3's AI cores last a day under full load

- 24 hours with language models on all eight A100 cores: no stall, at most 50 °C, and the live camera stayed healthy.
  The table is in `docs/source/k3-benchmarks.md`.

## 2.3.0+6 — 2026-12-26

Every single change since 2.2.1 is in the [work log](https://github.com/Kataglyphis/OmniAccelerANT/blob/develop/docs/changelog-archive-2.3.0.md).

### New in the app

- **Choose what the detection runs on.** On a computer with several devices, the Stream and Images pages list the CPU and
  every graphics card by name, and say why one cannot be used. The choice is kept.
- **Object detection in photos.** The Images page is on Linux, Windows and Android, and in the browser.
- **A language model on your computer.** The AI page downloads one, checks it and runs it without a server. In agent mode
  it can use the app's camera, and asks before every act.
- **Speech to text on Linux.** Record a clip and it is transcribed on this computer.
- **The app in the browser**, at `/app/` of the docs site: detection on your camera or a photo, and a small language model,
  all on your own device.
- **ESP32 boards from the browser.** The Device page reaches one over USB in Chrome and Edge.
- **Ctrl+K opens a command palette.**

### New in ObservANT

- **Questions about the visits.** A language model answers from the visit list, on the Stream page or over `/ask`.
- **Choose what the detection runs on** from its Camera page, without a restart.
- **No work without a camera.** The model rests until one is back, which saves two busy processor cores.
- **Safer updates.** A board goes back to the version before when the new one does not come up healthy.

### Packages

- **NVIDIA and AMD packages** for Linux and Windows, x64, each tested by hand on a real card before the release.
- **Linux:** the packages have a description, a licence and a version history in the software centre. The AppImages can
  update themselves with AppImageUpdate, and the flatpaks fetch the runtime they need.
- **Windows:** an installer replaces an older version, and a second build of the same one. ObservANT has its own icon, and
  its firewall rules hold on private and domain networks only.
- **Android:** the app is called OmniAccelerANT and asks only for the camera and the network. It detects on the camera's
  picture, with the class list and the threshold of the desktop.

### Before you update

- **Android:** uninstall the old app once. This release is the first with a lasting signing key; from now on updates
  install over each other.
- **ObservANT on Windows, in a network marked as public:** other devices no longer reach the page. Mark your home network
  as private in the Windows settings.
- **The portable Windows ZIP of the app** now holds one folder instead of loose files.

### 2026-12-25 — the AMD Linux packages can be tested under WSL

- `gpu-hand-receipt.sh` and `gpu-rehearsal.sh` take AMD under WSL too, in the `:latest-rocm` container. On an RX 9070 XT
  the tar, the DEB and the AppImage passed: detector, webcam path and text all ran on MIGraphX.
- The webcam check waits ten minutes instead of one: MIGraphX compiles the model first.
- ROCm 10.2 ended a healthy test under WSL now and then: it takes a long kernel after 30 idle seconds for a hang. The test
  turns that watch off, and its own limit of 45 minutes per step stays.

### 2026-12-25 — the shared code at its newest state, evening

- OxidANT, ANTfrastructure and ANThology move up. The browser's tokenizer is now `tokenizers` 1, and the licence list
  follows.
- In the browser, a chat with an own server ends after five minutes of silence, not after five minutes in all, and an
  empty answer names the server's own reason.
- In the browser, a server that is unreachable, refuses, falls silent or sends an over-long line now gets its own message
  instead of "generation failed".

### 2026-12-25 — one lasting signature for the Windows installers

- The MSI and the MSIX of both programs carry the project's own certificate instead of a new one per build. Whoever
  imported it once can install every later MSIX, and a changed installer shows.
- Windows still warns about an unknown publisher, because the certificate is self-signed.
- On `main` a build without the certificate fails, and so does one with another certificate.

### 2026-12-25 — one file rehearses the test on a graphics card

- `gpu-rehearsal.sh` and `Invoke-GpuRehearsal.ps1` try a run's GPU packages on any host, over SSH too, and file nothing.
  They check the tools and the disk, fetch the run's own scripts and pick the right card.
- The AMD Windows packages passed on an RX 9070 XT: the detector from MSI and MSIX, the
  webcam path and text ran on the card.

### 2026-12-25 — ObservANT can use the AI cores of a K3

- On a SpacemiT K3 the settings page offers the device `spacemit`. It runs the model on the AI cores, where a hand build
  took 43 to 59 ms instead of 236 ms. It is off until someone chooses it.
- The riscv64 package carries SpacemiT's plugin and its licence texts when the image it is built in has them. The
  published image does not have them yet.
- ANTfrastructure and OxidANT at their newest state.

### 2026-12-25 — the preview of `develop` is published again

- Its link check did not know the page's three new files and stopped the last three runs. A test now compares its list
  with the page, before the merge.

### 2026-12-25 — a camera page without a video says why, and rests

- When a firewall or a guest Wi-Fi blocks the video, the Stream page said "Negotiating the video stream" for ever. After
  two attempts it now names the cause, and tries again ever more rarely, down to once a minute.
- The waiting ring stops after 20 seconds. It redrew the page about 50 times a second, all night if need be.

### 2026-12-25 — the shared code moves up

- OxidANT with `jiff` 1.1, `minijinja` 3.1, `windows` 0.101 and `wasm-bindgen` 0.2.131, ANThology and ANTfrastructure at
  their newest state. The licence list follows.
- The scratch memory of a K3 comes from the board: its package names no licence, so no package of ours may hold it.

### 2026-12-25 — the browser app works offline

- After one visit the hosted app starts without a connection, and detection in photos works once it has run online. The
  page says when it is offline.
- A browser that is too old gets a hint instead of a white page. An in-app browser without a camera is sent to Safari
  or Chrome.

### 2026-12-25 — CUDA starts again

- **The NVIDIA packages could not use any NVIDIA card.** ONNX Runtime's CUDA provider is a plugin in the images since
  November, and OxidANT still loaded it the old way. `auto` hid it by falling back to the CPU. Fixed in OxidANT.
- **The AI page's local models run on NVIDIA cards.** The NVIDIA packages now carry GenAI's CUDA library, and OxidANT
  registers the CUDA plugin before it loads a model. Checked on an RTX 2080.
- The DirectML packages could already do it. The check's test model was the reason why it always fell back to the CPU.
- A GPU receipt now requires the text on the GPU, except for Linux AMD. `Invoke-GpuHandReceipt.ps1` no longer stops
  before it files the receipt: it left an empty `GITHUB_OUTPUT` behind.
- The package checks of both systems now demand that `cuda` is refused at the package's own plugin. Before, a machine
  without CUDA gave the same message for a good and a broken package.

### 2026-12-24 — the app wears the kataglyphis-theme

- The app's own parts are square like the family's slides: the video frame, the detection boxes, the charts, the start
  screen's button and the cookie notice. `test/square_corners_test.dart` keeps the Dart side that way.

### 2026-12-25 — faster answers on the K3, and a Pi 5 row

- `k3-llama.sh` builds llama.cpp with two open upstream changes. After 2048 tokens of text Qwen3 4B reads 44 % faster.
  A question to ObservANT's agent takes 13 s instead of 16 s, and all 26 answers are still right.
- `k3_llm.py --text-before` measures the speed after a longer text.
- `k3_load_test.py` loads the K3's AI cores for a day and stops when the live camera suffers.
- `docs/source/camera-performance.md` compares the Pi 5 with one to four threads. Two stay the right setting.

### 2026-12-25 — the improved agent on the K3

- ObservANT's agent answers all 26 test questions right with Qwen3 4B on the K3. Before, it was 22. An answer takes
  21 s instead of 33 s on the same cores, and 16 s with their scratch memory.
  The table and the data are in `docs/source/k3-benchmarks.md`.

## 2.2.1+5 — 2026-10-18

### Fixed

- **The Windows ObservANT's viewer check judges the 60 frames, not the teardown.** The release dry
  run failed once after the viewer's EOS, when the signaller lost its peer and `gst-launch` exited 1;
  that one error after the EOS passes now, any other still fails.

### Changed

- **The Pi Zero bundle copies its plugins through the hub's `gstreamer-bundle.sh` too**, so a
  missing plugin fails with the hub's one error instead of a hand-written loop's, and its list lost
  `sdp`, a plugin the image never had (it warned on every build; `webrtcsink` needs only the
  `libgstsdp` library, which the closure brings).

## 2.2.0+4 — 2026-10-17

### Added

- **The app's Windows installers** (2026-10-17, owner): every release carries an MSI and a signed MSIX of
  the main app for x64 and arm64, beside the zip. `Package-OmniAccelerANT.ps1` builds them from the
  runner on each lane's own Windows runner, with WiX 7.0.0 as the image pins it. The MSI installs into
  Program Files with a Start menu shortcut; the MSIX has `msix_config`'s identity and a test certificate,
  whose `.cer` ships beside it. `Test-OmniAccelerANTInstallers.ps1` installs both on x64 and on the arm64
  device, starts the app from each without any PATH help and removes both. `WindowsAppInstallers.Common`
  now holds the MSI and MSIX code ObservANT's packaging used alone, and the release collector expects
  the four new files.
- **Windows CI keeps sccache's cache across runs** (2026-10-17): the Release job of
  `windows-x64.yml` restores and saves `.ci-cache`, and `Build-Windows.ps1` moves it into the
  container's sccache directory and back. It switches itself on with the first `:winamd64`
  that carries the hub's sccache build, `0.18.0+1bd7432.pr2809`, which fixes clang-cl's
  module importers (mozilla/sccache#2876). On the older image it stays off and the build log
  says why.
- **sccache on the local Linux lanes has its own volume and the shared S3 level** (2026-10-17,
  owner): `Invoke-LinuxLane.ps1` keeps `/var/cache/sccache` on a named volume, so `flutter
  clean` no longer means a cold compile. It binds the host's key at `/run/secrets/sccache_s3`
  (`WindowsLaneSccache.Common`), and the lane waits for its uploads on exit. With both local
  caches deleted, the native lane hit 1,232 of 1,235 compiles from the bucket and took 5 min
  48 s, against 6 min 50 s cold. The web and android lanes pass with the level too.
- **The local Linux lanes run on a Linux host with a rootless engine** (2026-10-17): the
  driver runs them as root there, which is the host user, with `TAR_OPTIONS=--no-same-owner`.
  Before, uid 1001 could not write the checkout (`.dart_tool/package_config.json: Permission
  denied`). On such a host the driver also no longer reads Windows' `ProgramFiles`.
- **Turn the picture from the Stream page** (2026-10-16, owner): ⟲ and ⟳ beside each camera's
  name turn it a quarter each way, and the camera keeps it in its `settings.json`, so every
  board can sit at its own angle. The Camera page could do it before; now it is one click
  from the stream.
- **ObservANT without sudo** (2026-10-16): the tarball's `observant --install --user` installs
  it for the calling user, as a systemd user service with linger, its own settings in
  `~/.config/omni-observant/observant.toml` and a nightly user timer that installs a newer
  release's tarball once it matches `SHA256SUMS`. A Raspberry Pi 4 (himbeergsaelzweckle) runs
  it so. `test-observant-package.sh` and `test-observant-update.sh` cover it, the latter also
  without dpkg.
- **A Windows arm64 ObservANT** (2026-10-16): cross-built in `:winarm64`, its MSI installed and
  tested on `windows-11-arm`, and part of every release.
- **A release dry run** (2026-10-16): `gh workflow run release.yml --ref develop -f dry-run=true`
  runs every lane and the collector on `develop` and publishes nothing.
- **The Raspberry Pi 3 runs ObservANT** (2026-10-15, owner). himbeerGsaelz, a Pi 3 Model B with a
  Camera Module 3 Wide, runs the arm64 `.deb` at about 2 s per detection, 226 MB of memory;
  `docs/source/camera-streaming.md` § *Where it runs* lists every camera now.

### Fixed

- **The app flatpak starts again** (2026-10-17): it aborted at once (`No provider of
  eglGetPlatformDisplayEXT found`), because the launcher of the same day ran it under the bundled
  glibc 2.43 while org.freedesktop.Platform 26.08's Mesa needs 2.44. The hub's `bundle-loader.sh` now
  takes the bundled glibc only when the host's is older, and keeps it in `bundle/lib/glibc`;
  `runtime_paths.cc` turns GStreamer's scanner fork off wherever the bundled plugins are, since the
  bundle ships no scanner. The native lane starts the app flatpak for 20 s, and the bundle on both
  glibc paths (`KATAGLYPHIS_BUNDLED_GLIBC=1` forces the bundled one).
- **Whole-frame false visits** (2026-10-17, owner): ObservANT drops a detection covering more
  than `max_box_area` of the picture (default 0.9) before it counts. Eight of the test Pi's last
  20 visits were such boxes at scores near 0.3; `max_box_area = 1` keeps them.
- **The Linux app starts outside the build image.** The bundle carried GStreamer and ONNX
  Runtime but took `libstdc++` from the system, and the image's is GCC 16.2's
  (`GLIBCXX_3.4.36`), newer than any distro's, Ubuntu 26.04's included. It travels in
  `bundle/lib` now, and the `.deb` declares `libc6 (>= 2.43)`: the image's ORT and orc need its
  glibc, so the app runs on Ubuntu 26.04 and newer. Debian 13 and Ubuntu 24.04 need the image's
  loader as ObservANT carries it (ANTfrastructure BACKLOG CON97).
- **A clean-host job proves it** after each Linux lane: a bare `ubuntu-26.04` (`-arm`) runner
  installs the `.deb` with apt and starts it, the AppImage and the unpacked tarball for 20 s
  under Xvfb, the way the lane's launch smoke does inside the image.
- **The image's glibc travels too** (2026-10-17), so the app starts on Debian 13 and Ubuntu 24.04:
  `omni_accelerant` is a launcher that runs `omni_accelerant.bin` through the image's loader,
  kept beside it because Flutter finds `data/` from `/proc/self/exe`. The `.deb` no longer asks
  for `libc6 (>= 2.43)`. The flatpak installs the bundle whole, so its runner finds `data/` too.
- **The `.deb` declares `libegl1`, `libgles2` and `libgl1`.** That job's first run (38973418685)
  aborted the app at once with `Couldn't open libEGL.so.1`: libepoxy loads the GL libraries at
  run time, so no `NEEDED` names them, and GTK does not depend on them. Every desktop has them; a
  bare Ubuntu does not.
- **The Windows ObservANT carries ONNX Runtime's own DLLs**, the VC++ runtime included, so
  it starts on a Windows without Visual Studio's redistributable.
- **`inference = "auto"` runs the model on 1 GB boards** (OxidANT f8a2dfc). It skipped the model
  below 1024 MiB, but a 1 GB Pi 3 reports 905 MiB, so it streamed without detection; the line is
  768 MiB, above a 512 MB Pi Zero 2 W's ~430.

### Changed

- **The Linux app loads only its bundled GStreamer plugins** (2026-10-17, owner: the family's own
  GStreamer, never a distro's). `runtime_paths.cc` empties the system plugin path when the bundle
  carries its plugins, so a host's distro plugins never load beside them.
- **The app bundle and ObservANT copy their GStreamer plugins through the hub's
  `gstreamer-bundle.sh`** (CON100): one shared copy with one error for a missing plugin, instead
  of three hand-written loops; the app's element gate is the hub's `check` behind a thin wrapper.
- **The hub at `5c65bec8`, AccelerANTgine at `24de58f`.** The app's AppImage and ObservANT's take
  the image's pinned AppImage runtime instead of downloading `continuous` (`appimagetool` 1.9 never
  read the staged one), and ObservANT's packager uses the hub's `app_packaging_appimage_runtime_file`
  instead of its own copy; the bundle launcher leaves no stray child behind its `exec`; the linked
  AccelerANTgine library gives the bundle's GStreamer a registry of its own.
- **A gate proves every pipeline element loads from the bundle alone.**
  `check-bundle-gst-elements.sh` runs the image's `gst-inspect-1.0` under the app's plugin
  environment for each element the Linux pipelines name, after the closure gate; a stub suite
  plants the ways it must fail, and a Dart test ties the list to the Dart pipelines.
- **The Windows ObservANT ships the web build as Linux does** (2026-10-17): without the `wimp` and
  `webparagraph` renderers and the `*.symbols` maps (about 18 of 55 MB less), and on x64 with a zopfli
  `.gz` beside each file the server gzips, so the service no longer compresses them at run time.
  The arm64 package still gzips at run time: its producer cannot run where it is packaged.
- **One icon for the family: the ant** (2026-10-17, owner). The README logos and the plugin example
  app's Android and Windows icons are now the app's own ant (`assets/icons/kataglyphis_app_icon.png`),
  which the app already used.
- **A build report that was committed by mistake is gone** (2026-10-17):
  `android/build/reports/problems/problems-report.html` (134 KiB, Gradle's problems report)
  came in with a47525e. `/android/build/` is ignored now, so the next one stays out.
  OxidANT moves to 41845f9, whose README image is a 2.1 MiB WebP instead of a 7.5 MiB GIF.

- **A camera nobody named shows its host name** (OxidANT aa3e13e) instead of "ObservANT", so
  two new cameras differ in the Stream page's list from the start; a name from the settings or
  the Camera page still wins.
- **The Dart coverage floor is 96 %** (97.2 % measured), up from 95.
- **A release carries the app for every platform** (2026-10-16, owner): the Linux packages for
  x64 and arm64, the Android APK, and the Windows x64 and arm64 apps as zips, beside the
  ObservANT packages, which were all 2.1.0 carried. `release.yml` downloads every lane's
  uploads and `scripts/linux/collect-release-assets.sh` picks and names them (a flatpak gets its
  arch, the APK comes out of its tarball); it fails on an upload it has no rule for and on a
  missing platform. Publishing moved to the hub's `publish-github-release.sh`, which OxidANT
  shares; `scripts/linux/publish-release.sh` and its test are gone.
- **The native lane's Dart tests run once**, coverage included (hub `flutter_checks.sh
  --coverage`): about 42 s less on every push to `develop`.

## 2.1.0+3 — 2026-10-15

The first release made by a merge into `main`, and the first the ObservANT cameras update
themselves from. Most of it is the cat cam, ObservANT since 2026-10-14, whose guide is
`docs/source/camera-streaming.md` § *The ObservANT package*.

### Added

- **Branches, CI rounds and releases** (2026-10-15, owner; the family's rule in
  ANTfrastructure's `docs/branch-and-release-strategy.md`). A push to `develop` runs Linux x64
  alone; the Linux arm64, Windows x64 and arm64, Android and web lanes run when a commit message
  asks with `[ci <lane>]` (`[ci windows]`, `[ci arm64]`, `[ci all]`), read by the new
  `on-request.yml`, or by hand, since every lane has *Run workflow* now. `main` moves only
  by the owner's fast-forward to a fully green `develop` commit.
- **Releases, and cameras that update themselves** (2026-10-15, owner). Every push to `main`
  runs the new `release.yml`: every lane once more, then the tag `v<version>` and a GitHub
  release with `web.yml`'s tested ObservANT packages, a `SHA256SUMS` and the version's
  CHANGELOG section as notes, only when every lane is green. A version that is released
  already, or has no CHANGELOG section, stops it within a minute
  (`scripts/linux/publish-release.sh --check`). The `.deb` brings `omni-observant-update.timer`: every night
  it installs a newer release's package for the camera's architecture once it matches the
  release's checksum, and leaves the camera alone otherwise; `systemctl disable --now
  omni-observant-update.timer` turns it off. Both are tested: the release script against a
  stand-in `gh` in the native lane, the updater against a local stand-in for GitHub in the
  package jobs (an update, no downgrade, a bad checksum, a missing architecture).

- **Visit statistics on the Stream page** (2026-10-15, owner). A *Visits* button opens the
  last two weeks: visits today and in all, the average stay, and bars per day and per hour of the
  day, counted in the viewer's own time zone. They come from ObservANT's new `/visits` (OxidANT),
  which keeps every visit of the last 30 days in `visits.json` and is read only while the panel
  is open, every minute; `/healthz`, which the page polls, stays as small as it was.
  `test/visit_stats_test.dart` covers the counting at the window's and midnight's edges, the
  average over the visits that left, and the panel opening, closing and a camera that does not
  answer.

- **The Camera page's requests to ObservANT are tested in Chrome** (2026-10-15).
  `observant_api_web.dart`, which reads `/healthz` and `/settings` and saves settings, had no
  test, since it loads only in a browser. `test/observant_api_web_test.dart` runs in the web
  lane's Chrome (`@TestOn('browser')`, so the VM lanes skip it), swaps the page's `fetch` for a
  fake and checks each request's URL, method, `content-type`, JSON body and timeout, and that an
  error status or a failed request reads as nothing. It fails against a `PUT` and against a
  page that ignores the status.

- **Benchmarks in the projects' own tooling, tracked in CI** (2026-10-14, owner). The Flutter side
  is `integration_test/performance_test.dart` under `flutter drive --profile` with
  `test_driver/perf_driver.dart`: `watchPerformance` times the start, three rounds through every
  tab and resizes across both breakpoints. The native lane runs it on x64 under Xvfb, and
  `scripts/linux/frontend-perf-report.py` compares it in the run's summary with the median of
  the default branch's last 20 runs (2026-10-15; first against the run before, which a slow
  creep never crossed): above +25 % it warns, and an average or 90th-percentile build time at
  double the median fails the lane once 3 earlier runs exist. The Rust side is OxidANT's
  Criterion benches under `cargo bench`, judged the same way. `bench/page-perf.mjs` also times
  the signalling socket now, and `scripts/linux/flutter-trace-summary.py` names what a slow
  frame builds (how the 0.94 s start-up block below was found).

- **A test audit, and tests that can fail** (2026-10-15, the owner asked whether the tests catch
  regressions). `docs/source/testing.md` says what each kind of test proves, the rules that
  keep a green run honest, and the gaps still open. Here:
  - `test/widget_test.dart` asserted only that `App` existed after pumping it;
    `test/bootstrap_settings_test.dart` reads the shipped settings files instead (locales
    against the translations, unique blog routes, every post's markdown present).
  - `test/app_layout_test.dart` also checks each route lands on its page, not `ErrorPage`; a
    planted `/noSuchPage` now fails it.
  - The plugin's Linux gtest has six tests of the texture beside `GetPlatformVersion`: pipeline
    errors as Dart sees them, a transparent test pattern shown opaque, `knt_push_frame`'s codes
    and registry. Each was run against a planted bug in `my_texture.cc`.
  - The perf scripts have a 23-assertion suite in the native lane, and the frame timings are
    kept in `out/perf/`, which the docs step's `flutter clean` no longer deletes.
  - In the submodules: OxidANT tests its webcam engine with its real features, property-tests
    ObservANT's network and config inputs, holds every crate to its own coverage floor, and
    caught 142 of 145 planted bugs in ObservANT's network code (mutation testing);
    AccelerANTgine fails its Linux lane on a skipped test or a UBSan report and keeps
    `main()` out of its library; ANThology tests its settings readers instead of `expect(1, 1)`.

- **Performance tools and a baseline** (2026-10-14, the owner's benchmark).
  `scripts/linux/observant/bench/model.sh` times models in the installed service on a board,
  `viewer.sh` measures a board idle and with one viewer plus the page's cold load
  (`page-perf.mjs`), and camera-performance.md § *Measuring performance* keeps the numbers: the
  model is 99 % of a detection, every viewer costs an encoder, and plain HTTP makes browsers
  load the 0.75 MB larger renderer.
- **"Too dark" on the Stream page** (2026-10-14). ObservANT's `/healthz` says `dark` while
  its picture is black, as a camera without IR is at night and the model idles; the status
  line says so instead of looking like a quiet camera.

- **"Recent detections" on the Camera page** (2026-10-14): the last five arrivals with their
  pictures, each with "Not a cat", which ignores the spot it was seen at. A false arrival is
  seldom on screen when it happens, so the live button alone rarely caught one.

- **An overview of the other cat cams, and a calmer Stream page** (2026-10-14). With
  `peers` in `catcam.toml`, the Stream page shows a card per other cat cam: its name,
  picture and cat. It also says since when a cat cam is unreachable, folds out the whole
  visit log, shows each earlier video with its arrival's picture, and closes the video of
  a tab hidden for a minute. `/healthz` names the build (`version`, also on the Camera
  page) and the tabs connected (`viewers`); more than `max_viewers` (8) get `503`.

- **"Not a cat", and a cat must move to arrive** (2026-10-14). Under the Camera page's
  preview, "Not a cat" marks the boxed spot, such as a drying rack, so the cat cam ignores
  it from then on; the marked spots show grey, and "Watch again" forgets them. And a
  detection now starts a visit only where something moved in the last 10 s, so a still
  object the model takes for a cat never counts, while a cat that sits down stays counted.

- **A Camera page for the cat cam's settings** (2026-10-13), in the bottom bar beside
  Stream. ⟲ and ⟳ turn the picture a quarter each way, for a board that gets moved about; a
  slider sets how sure detection must be before a cat counts, against false alarms; a field
  renames the camera. A live preview shows the result, the score of the last detection under
  the slider says where a false one sits, and a table shows what the camera runs.
  The cat cam applies each change at once and keeps it across restarts. It turns the
  picture itself, so detection, the arrival picture and the clips turn with the stream, and
  a quarter turn is bordered into the frame now, where it used to come out stretched.
- **An installable cat cam** (2026-10-05/06). The `cat_webrtc` producer, its GStreamer
  plugins, the chain ONNX Runtime, the model and the web build travel as one bundle:
  a .deb with a systemd service and a ufw profile, an AppImage that runs it or installs
  it as that service, and a flatpak. On Windows it is an MSI and a signed MSIX, each
  starting at logon with a firewall rule for the LAN. `web.yml` packages each one and
  install-tests it.
- **The cat cam on riscv64** (2026-10-13). `package-catcam.sh` builds its .deb and tarball
  natively on a riscv64 board, in that board's own `:latest`; no AppImage or flatpak, as
  flatpak has no riscv64 runtime. It runs on a SpacemiT board with a USB webcam, at about
  24 fps to a browser on the LAN. No CI lane builds it yet.
- **It reports the cat** (2026-10-11/12). `/healthz` says whether a cat is in view,
  when one last was, how many visits it counted, and when the latest 20 began and how
  long they lasted. `/snapshot.jpg` is the latest
  boxed frame and `/arrival.jpg` the frame each arrival was confirmed on. A cat counts
  after two detections in a row. Visits and the arrival frame outlive a restart.
- **It can notify** (2026-10-12): `notify_url` gets every arrival and departure as a
  JSON POST, which a Home Assistant webhook trigger takes as it is.
- **The Stream page shows the cat** (2026-10-12). Under the video: the cat cam's name,
  then "Cat in view", "Cat last seen: 14:32" or "No cat seen yet" in English or German,
  the latest visits with their stays, and the last arrival's picture. On a phone the video keeps its 4:3 and the line wraps.
- The web app boots without its Rust core, as Firefox and Safari need without
  cross-origin isolation; `serve.sh --http` serves the page with no certificate
  (2026-10-05).
- The integration test runs on Windows x64 and arm64, through `flutter drive` against
  the clang-cl app (2026-10-04/05).

### Fixed

- **The blog overview sorts the way its header arrow points** (2026-10-15, ANThology 1f1c56b).
  Its table, ANThology's `AnthologyTable`, sorted a header tap in the direction from before the
  tap, and since the overview sorts on load, a tap on another column only flipped the load
  column again. Two cells with the same text in one row also both took the first one's width.
  ANThology's first table tests found all three.

- **The native app's first frame no longer waits for libcamera** (2026-10-15). The Stream page
  probed the Rust core with `listCameras()`, a synchronous bridge call that starts the GStreamer
  device monitor, so the first frame's build took 963 ms of which `StreamPage` held 938 ms
  (profile build, Pi 5, `debugProfileBuildsEnabled`). The probe is now OxidANT's compile-time
  `webcamInferenceAvailable()`, and `listCameras()` is async, run only from the camera list.
  `integration_test/performance_test.dart` measured the start's worst frame at 1,895 ms before
  and 25.5 ms after; `test/stream_page_rust_test.dart` fails if the page enumerates again.

- **The app keeps its state, the Camera page recovers, and the Stream page names the animal**
  (2026-10-14, the deep review).
  - ANThology's app shell no longer rebuilds the app and its router on every resize or open
    keyboard, which closed panels and could close a phone's keyboard while typing a name.
  - The Camera page keeps a camera's last answer while it restarts, says "Camera unreachable
    since …", asks again every 3 s, and offers "Try again" when the first look fails; before,
    one failed load left it on "not reachable" until the tab was switched.
  - The Stream page says "Dog in view" for the open visit's class instead of the watch list,
    and names each visit's class once more than one is watched.

- **ObservANT is harder to misuse from the LAN** (2026-10-14, the deep review). Reads now
  need a local host name too, so a website using DNS rebinding cannot fetch the camera's
  pictures; 128 connections at most and a 10 s limit for a request head keep one device from
  exhausting the service; a model that keeps failing turns `/healthz` to `ok: false`; and
  with the privacy filter on, the classes are locked to `observant.toml`, since watching
  `person` from the page would have shown people unblurred. The Camera page then shows the
  classes without the editor. Detail: OxidANT's CHANGELOG and camera-streaming.md.

- **The app no longer calls itself "Blog von Jonas Heinle"** (2026-10-14, owner). The app
  bar showed `appNameDe`/`appNameEn` and the browser tab `appTitleDe`/`appTitleEn` from
  `assets/settings/app_settings.json`, which still held the old blog's name and slogan;
  `onGenerateTitle` even overrode `web/index.html`'s `<title>`. All four are
  `OmniAccelerANT` now, and `test/pinned_artefacts_test.dart` fails when they, the
  `<title>` and the manifest's `name` drift apart.

- **Coming back to an open cat cam tab plays again** (2026-10-14). After a sleep or a Wi-Fi
  change the page could keep a signalling socket that looked open and carried nothing, and
  stayed on "Der Videostream wird ausgehandelt" while a new tab played. The page now
  rebuilds that connection when it returns from a long absence, when a session gets no
  answer for 15 s, and when the picture stops moving for 10 s; its status requests give up
  after 8 s.

- **The cat cam review's fixes** (2026-10-13; OxidANT's changelog has the detail).
  - Each of the last five arrivals keeps its own picture (`/arrival.jpg?t=`), so a false
    visit no longer swaps the picture in the cat's phone notification.
  - A second arrival during a clip's recording gets its own clip.
  - A webhook delivery that fails is tried again for up to ten minutes, in order.
  - `/healthz` is `ok: false` with a `problem` when the camera delivers no frames or a
    test pattern stands in for it; the Stream and Camera pages show the problem.
  - Another site's page can no longer open the stream or change a setting (`403`); a
    reverse proxy's name goes into the new `allowed_hosts`.
  - `catcam.toml` is `640 root:omni-catcam`, since a `notify_url` can carry a webhook
    secret, and an upgrade takes the world's read off an older one.
  - The service comes back after any exit (`Restart=always`) and starts after
    `time-sync.target`.
  - The Camera page's slider note reads "Last detection: 34 %": it is every detection's
    score, not only an arrival's.

- **The Impressum no longer shows a commented-out phone number** (2026-10-13). The
  Markdown renderer printed `<!-- Telefon: … -->` as text, there and on two blog pages;
  ANThology strips HTML comments outside code blocks now, and a test fails any page that
  would show one.
- **Android's "Camera (ahc2src)" button opens the camera** (2026-10-13), not the
  bouncing test pattern its unknown source name fell back to. A pattern button that
  fails reports its own error rather than "No video source worked" over sources it
  never tried.
- **The footer shows all seven social icons** (2026-10-12). Icon tree shaking had kept
  GitHub's alone, because ANThology held the others in a map that was not `const`.
- **The loading screen and cookie notice fit a phone** (2026-10-12). The page had no
  viewport tag, so a phone laid both out 980 px wide, like a desktop, until Flutter
  started. The cookie notice now stacks its text above a full-width button there.
- **The About page's skills fit a phone**, a title above each list instead of words
  broken mid-word, and the footer's copyright runs to the current year (2026-10-12).
- **The video box speaks the page's language** (2026-10-12): its status lines were
  English on the German page.
- **The desktop footer shows all its page links** (2026-10-12). Held at 150 px, it cut
  off the fourth row; it now takes its content's height. A new test lays the whole app
  out at phone, tablet and desktop size with the real font, and caught it.
- **The camera stream survives a language or theme change** (2026-10-12). Either left
  the video box at "Connecting to the signalling server", because the remounted view
  waited for connection events that had fired long before. The stream now lives in one
  controller per page load: a remount keeps the playing session, and a view that
  comes back later opens one at once.

### Changed

- **The detection model is DEIM-D-FINE-N (Apache-2.0), fetched by checksum instead of
  tracked** (2026-10-14, owner). It replaces the AGPL-3.0 YOLO26n (ObservANT) and YOLOv10m
  (the Linux bundle), whose files sat in AccelerANTgine's and OxidANT's trees. The new
  repository [ModelANT](https://github.com/Kataglyphis/ModelANT) builds it from DEIM's
  pinned checkpoint and releases it; OxidANT's `resources/models/models.lock` pins its URL
  and SHA-256, and its `fetch-models.sh` / `Get-Models.ps1` put it, its license and notice
  where the native lane, the Linux bundle and the ObservANT `.deb`, AppImage, flatpak, MSI
  and MSIX expect them. The packages ship the license and notice in `share/doc`, and the
  MSI's license page names Apache-2.0 instead of AGPL-3.0. On 12 arrival pictures of the
  three boards it found the cats more often and more surely than YOLO26n, at about 260 ms a
  run instead of 190 ms on a Pi 5. Docs: camera-streaming.md § *The detection model*.
- **The cat cam is ObservANT** (2026-10-14, the owner's name): a general detector for which
  cats are the default (`classes`, the Camera page's "What it detects"). The package is
  `omni-observant` in `/opt/omni-observant`, the service and user `omni-observant`, the
  settings `/etc/omni-accelerant/observant.toml`, the state `/var/lib/omni-observant`, the
  firewall profile `OmniObservANT`, the flatpak `org.kataglyphis.omni-observant`, the Windows
  MSI and MSIX `ObservANT` (the MSI keeps its upgrade code). Scripts moved to
  `scripts/linux/observant/` (`package-observant.sh`, `test-observant-package.sh`,
  `package/`) and `scripts/windows/observant/`; `web.yml`'s jobs are `observant` and
  `observant-windows`. `/healthz`'s `cat` is `detection`; the page reads both.
  - **The upgrade is in place.** The .deb replaces and conflicts with
    `omni-accelerant-catcam`, so `dpkg -i` removes the old package, and its setup takes over
    `catcam.toml`, `/var/lib/omni-accelerant-catcam` (visits, photos, clips, page settings)
    and an allowed `OmniCatCam` firewall rule; the old copies stay. An AppImage install from
    before is stopped and removed. The package test plants such an install and checks it.
  - **The page speaks of what it watches:** "Katze / Hund im Bild", "Zuletzt gesehen",
    "Fehlalarm" instead of "Keine Katze", "Andere Kameras"; the class names in German on the
    German page.

- **The cat cam needs a fraction of the CPU** (2026-10-11/12, measured on a Pi 5).
  - ONNX Runtime runs on two threads that sleep between runs, not four that spin: 131 %
    to 70 % of a core on the live camera.
  - While nothing moves, the model runs every 5 s, and not at all on a black picture: a
    still, empty scene went from 74 % to 12 % of a core, a dark room at night to 2 %.
  - A cat in view that does not move is looked at half as often (2026-10-13): a drying
    rack counted as a cat went from 69 % to 36 % of a core.
  - Frames stay I420 from the camera to the encoder.
  - The web build goes out gzipped, and a revalidation answers 304 without reading a file.
- **92 kB less on every first visit** (2026-10-13): Roboto's Medium Italic face, which
  nothing draws, is no longer declared, so Flutter web no longer fetches it.
- **Every build is 7.6 MB lighter** (2026-10-12, ANThology 3e30917): the 404 page's
  animation is a 0.85 MB WebP instead of a 4.9 MB GIF, and the 3.6 MB GIF the landing
  page no longer shows is gone. The web, Linux, Windows and Android builds all bundle
  ANThology's images.
- **The cat cam's web build ships zopfli-compressed** (2026-10-12): a phone's first visit
  is 4.46 MB, 160 kB less, and the board compresses nothing at run time. The packages leave
  out two Flutter renderers this build never loads, and the debug maps.
- **The service runs sandboxed** (2026-10-12): `systemd-analyze security` rates the unit
  1.8, down from 8.7, and the package test holds it at 2.5 or less.
- **The web build's first load is 2.8 MB lighter** (2026-10-12). Flutter web fetches
  every font its manifest declares before the first frame, and two of the three
  families were never rendered: this repo's Noto Sans (4 faces) and ANThology's
  Montserrat (18). The cat cam page's cold load went from 7.36 MB in 71 requests to
  4.55 MB in 49, and on a 10 Mbit/s link its first video frame from 7.7 s to 5.6 s.
  Pages render pixel for pixel as before. The checkout is 48 MiB lighter too.
- **The checkout is 6.6 MiB, down from 99 MiB** (2026-10-12). Every tracked file nothing
  referenced went: `dummy_assets/` (79.7 MiB), an unlisted video (12.3 MiB),
  `assets/images/barbell.png`, gstwebrtc-api's demo page and the UMD build only it
  loaded (both published with every web build), and ANThology's `Untitled.md`.
- **The app icons are 8-bit PNGs** (2026-10-12). They were stored at 16 bits per
  channel, which no browser shows: Chrome decodes old and new to the same pixels. The
  192 px icon Chrome fetches with every cold load is 26 kB instead of 123 kB, and the
  ten web and Android icons together 0.3 MB instead of 1.7 MB.

## 2.0.0+2 — 2026-10-01

A major release over `1.1.0+1` (2026-03-09): installs of 1.x do not upgrade in
place, so the major number moves. No tag is cut with this entry.

### Breaking

- **The app is OmniAccelerANT** (2026-09-05). The package and executable are
  `omni_accelerant` (was `kataglyphis_inference_engine`), the Linux packages
  `omni-accelerant`, the Linux application id `org.kataglyphis.omniaccelerant`,
  the Android application id `org.kataglyphis.omniaccelerant`, and the MSIX
  identity `Kataglyphis.OmniAccelerANT` (was
  `Kataglyphis.KataglyphisInferenceEngine`). A 1.x install stays beside a 2.x
  one until it is removed. The web build keeps its IndexedDB name, so a
  browser's data survives.

### Added

- Rust-owned webcam inference on the Stream page — Windows first, Linux since
  2026-09-16 — with frames pushed through the plugin's `knt_push_frame` C ABI.
- A Windows arm64 app, cross-built natives plus a native Flutter build on
  `windows-11-arm`.
- The live cat-detection WebRTC stream on the web build, served by
  `scripts/linux/cat-stream/serve.sh`, with producers on a Pi 5, a Pi Zero 2 W
  and a RISC-V board.
- Relocatable Linux packages (tar, deb, AppImage, flatpak) that carry their
  GStreamer and ONNX Runtime closure and the detector model; the flatpak has
  camera access (`--device=all`).
- Only the image's chain-built ONNX Runtime ships, proved by ANTfrastructure's
  G6 census on every lane.
- Every test runs on every lane that can host it:
  AGENTS.md § *What each lane tests*.
