# Support Matrix

What each target and accelerator can do, feature by feature. The table is rendered from
[`docs/parity.toml`](https://github.com/Kataglyphis/OmniAccelerANT/blob/develop/docs/parity.toml), which names the
test behind every `yes` and `part` and the `BACKLOG.md` row behind every `part` and `no`. The lint gates
(`run-lint-gates.sh --agents-drift`) fail a cell without a test, an approved n/a or an open row, and a table cell
here that the manifest contradicts. After a manifest change:

```bash
python3 third_party/ANTfrastructure/linux/scripts/parity_manifest.py --root . --write
```

The feature IDs are the owner's target-parity plan of 2026-11-30: camera (C), agentic LLM (A) and frontend (F).
A GPU column claims only what ran with its own accelerator; until the hardware receipts (TP-W3.1) and the GPU steps
(TP-W1.5) land, its runtime cells read `no`. Widget tests run on the Dart VM and count for every desktop variant.

<!-- parity-matrix:begin -->
<!-- Rendered from docs/parity.toml by the hub's parity_manifest.py --write; edit the manifest. -->

| Feature | Windows x64 (CPU) | Windows x64 NVIDIA (CUDA) | Windows x64 AMD (DirectML) | Windows arm64 (CPU) | Linux x64 (CPU) | Linux arm64 (CPU) | Linux x64 NVIDIA (CUDA) | Linux x64 AMD (MIGraphX) | Web /app/ (WASM, WebGPU) | ObservANT board page (CPU) | Android arm64 (CPU) |
| --- | :---: | :---: | :---: | :---: | :---: | :---: | :---: | :---: | :---: | :---: | :---: |
| C1 Camera source | yes | no | no | yes | yes | part | no | no | yes | yes | no |
| C2 Detector contract | yes | no | no | yes | yes | yes | no | no | part | part | no |
| C3 Overlay | part | part | part | part | part | part | part | part | part | part | no |
| C4 Class and score controls | part | part | part | part | part | part | part | part | no | yes | no |
| C5 Provenance | part | no | no | part | part | part | no | no | yes | part | no |
| C6 EP choice | no | no | no | no | no | no | no | no | part | no | no |
| C7 Stats | yes | yes | yes | yes | yes | yes | yes | yes | yes | yes | no |
| C8 Still image | no | no | no | no | no | no | no | no | yes | no | no |
| C9 ESP32 reaction | part | part | part | part | yes | part | yes | yes | no | no | no |
| C10 Events | n/a | n/a | n/a | n/a | n/a | n/a | n/a | n/a | n/a | yes | n/a |
| A1 Chat | yes | no | no | yes | yes | yes | no | no | yes | no | part |
| A2 Structured output | yes | no | no | no | yes | yes | no | no | no | no | no |
| A3 Tool calling | no | no | no | no | no | no | no | no | no | no | no |
| A4 Agent loop | no | no | no | no | no | no | no | no | no | no | no |
| A5 One tool set | no | no | no | no | no | no | no | no | no | no | no |
| A6 Tool-calling model | no | no | no | no | no | no | no | no | no | no | no |
| A7 Model delivery | part | no | no | part | part | part | no | no | part | no | no |
| A8 Agent safety | no | no | no | no | no | no | no | no | no | no | no |
| F1 Navigation by capability | part | part | part | part | part | part | part | part | part | no | part |
| F2 One camera page | no | no | no | no | no | no | no | no | no | no | no |
| F3 Translated, saved appearance | no | no | no | no | no | no | no | no | no | no | no |
| F4 EP and model chip | no | no | no | no | no | no | no | no | part | no | no |
| F5 Model management | no | no | no | no | no | no | no | no | part | no | no |
| F6 Agent UI | no | no | no | no | no | no | no | no | no | no | no |
| F7 Shared status widgets | no | no | no | no | no | no | no | no | no | no | no |
| F8 Accessibility | no | no | no | no | no | no | no | no | no | no | no |

`yes` a test proves it, `part` a test proves part and a row closes the rest, `no` a row closes it, `n/a` approved as not applicable.

The rows that close the `part` and `no` cells:

- **LAI-H2**: A2 on Windows arm64
- **TP-W1.5**: C1 on Windows x64 NVIDIA, Windows x64 AMD, Linux x64 NVIDIA, Linux x64 AMD; C2 on Windows x64 NVIDIA, Windows x64 AMD, Linux x64 NVIDIA, Linux x64 AMD; C5 on Windows x64 NVIDIA, Windows x64 AMD, Linux x64 NVIDIA, Linux x64 AMD; A1 on Windows x64 NVIDIA, Windows x64 AMD, Linux x64 NVIDIA, Linux x64 AMD; A2 on Windows x64 NVIDIA, Windows x64 AMD, Linux x64 NVIDIA, Linux x64 AMD; A7 on Linux x64 AMD
- **TP-W1.9**: C2 on Web /app/, ObservANT board page; C9 on Android arm64
- **TP-W2.1**: A7 on Windows x64 NVIDIA, Windows x64 AMD, Linux x64 NVIDIA
- **TP-W2.2**: A7 on Windows x64, Windows x64 NVIDIA, Windows x64 AMD, Windows arm64, Linux x64, Linux arm64, Linux x64 NVIDIA, Linux x64 AMD, Web /app/; F5 on every target
- **TP-W2.4**: A1 on Android arm64; A2 on Android arm64; A3 on Android arm64; A4 on Android arm64; A7 on Android arm64
- **TP-W4.2**: C5 on Windows x64, Windows arm64, Linux x64, Linux arm64, ObservANT board page; C6 on Windows x64, Windows x64 NVIDIA, Windows x64 AMD, Windows arm64, Linux x64, Linux arm64, Linux x64 NVIDIA, Linux x64 AMD, Web /app/, ObservANT board page; F4 on every target
- **TP-W4.3**: C6 on Windows x64, Windows x64 NVIDIA, Windows x64 AMD
- **TP-W5.1**: C8 on Windows x64, Windows x64 NVIDIA, Windows x64 AMD, Windows arm64, Linux x64, Linux arm64, Linux x64 NVIDIA, Linux x64 AMD, Android arm64
- **TP-W5.2**: C4 on Web /app/
- **TP-W5.3**: C1 on Android arm64; C2 on Android arm64; C3 on Android arm64; C4 on Android arm64; C5 on Android arm64; C6 on Android arm64; C7 on Android arm64; C8 on Android arm64
- **TP-W5.4**: C1 on Linux arm64
- **TP-W5.7**: C9 on Windows x64, Windows x64 NVIDIA, Windows x64 AMD, Windows arm64, Linux arm64, ObservANT board page
- **TP-W5.9**: C6 on ObservANT board page
- **TP-W6.2**: A3 on Windows x64, Windows x64 NVIDIA, Windows x64 AMD, Windows arm64, Linux x64, Linux arm64, Linux x64 NVIDIA, Linux x64 AMD
- **TP-W6.3**: A4 on Windows x64, Windows x64 NVIDIA, Windows x64 AMD, Windows arm64, Linux x64, Linux arm64, Linux x64 NVIDIA, Linux x64 AMD, Web /app/
- **TP-W6.4**: A5 on every target; A8 on every target
- **TP-W6.5**: F6 on every target
- **TP-W6.6**: A6 on every target
- **TP-W6.7**: A2 on Web /app/; A3 on Web /app/
- **TP-W6.8**: A1 on ObservANT board page; A3 on ObservANT board page; A4 on ObservANT board page
- **TP-W8.5**: C9 on Web /app/
- **TP-W8.7**: C8 on ObservANT board page; A1 on ObservANT board page; A2 on ObservANT board page; A7 on ObservANT board page; F1 on ObservANT board page
- **TP-W9.1**: F1 on Windows x64, Windows x64 NVIDIA, Windows x64 AMD, Windows arm64, Linux x64, Linux arm64, Linux x64 NVIDIA, Linux x64 AMD, Web /app/, Android arm64
- **TP-W9.2**: C3 on Windows x64, Windows x64 NVIDIA, Windows x64 AMD, Windows arm64, Linux x64, Linux arm64, Linux x64 NVIDIA, Linux x64 AMD, Web /app/, ObservANT board page; C4 on Windows x64, Windows x64 NVIDIA, Windows x64 AMD, Windows arm64, Linux x64, Linux arm64, Linux x64 NVIDIA, Linux x64 AMD; F2 on every target
- **TP-W9.3**: F3 on every target
- **TP-W9.4**: F7 on every target
- **TP-W9.5**: F8 on every target
- **TP-W9.6**: F3 on every target
- **TP-W11.1**: C6 on Windows arm64, Linux arm64

Not applicable, with the approval:

- **C10** on Windows x64, Windows x64 NVIDIA, Windows x64 AMD, Windows arm64, Linux x64, Linux arm64, Linux x64 NVIDIA, Linux x64 AMD, Web /app/, Android arm64: events stay ObservANT-only (owner 2026-11-30, decision 3)

<!-- parity-matrix:end -->

## Outside the matrix

- **Linux arm64 NVIDIA:** not supported (owner, 2026-11-30): no lane and no release.
- **The ObservANT boards** (Pi 3, 4, 5, Zero 2 W, riscv64) run the board page's column; their package checks are
  in [Camera Streaming](camera-streaming.md#tests).
- **The ESP32 firmware** is a C9 peer, not an app target; its CI build is TP-W1.7.
