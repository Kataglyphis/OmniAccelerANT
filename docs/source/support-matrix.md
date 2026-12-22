# Support Matrix

What each target and accelerator can do, feature by feature. The table is rendered from
[`docs/parity.toml`](https://github.com/Kataglyphis/OmniAccelerANT/blob/develop/docs/parity.toml). It names the
test behind every `yes` and `part`. It also names the `BACKLOG.md` row behind every `part` and `no`. The lint gates
(`run-lint-gates.sh --agents-drift`) fail a cell with no test, n/a approval or open row. They fail a cell the
manifest contradicts. After a manifest change:

```bash
python3 third_party/ANTfrastructure/linux/scripts/parity_manifest.py --root . --write
```

The feature IDs follow the owner's target-parity plan. C is camera, A agentic LLM, F frontend.
A GPU column claims only what ran with its own accelerator. Its runtime cells read `no` until the receipts (TP-W3.1)
and GPU steps (TP-W1.5) land. Widget tests run on the Dart VM and count for every desktop variant.

<!-- parity-matrix:begin -->
<!-- Rendered from docs/parity.toml by the hub's parity_manifest.py --write; edit the manifest. -->

| Feature | Windows x64 (CPU) | Windows x64 NVIDIA (CUDA) | Windows x64 AMD (DirectML) | Windows arm64 (CPU) | Linux x64 (CPU) | Linux arm64 (CPU) | Linux x64 NVIDIA (CUDA) | Linux x64 AMD (MIGraphX) | Web /app/ (WASM, WebGPU) | ObservANT board page (CPU) | Android arm64 (CPU) |
| --- | :---: | :---: | :---: | :---: | :---: | :---: | :---: | :---: | :---: | :---: | :---: |
| C1 Camera source | yes | no | no | yes | yes | part | no | no | yes | yes | no |
| C2 Detector contract | yes | no | no | yes | yes | yes | no | no | yes | yes | no |
| C3 Overlay | yes | yes | yes | yes | yes | yes | yes | yes | yes | yes | no |
| C4 Class and score controls | yes | yes | yes | yes | yes | yes | yes | yes | yes | yes | no |
| C5 Provenance | yes | no | no | yes | yes | yes | no | no | yes | yes | no |
| C6 EP choice | part | no | no | part | yes | part | no | no | yes | no | no |
| C7 Stats | yes | yes | yes | yes | yes | yes | yes | yes | yes | yes | no |
| C8 Still image | yes | no | no | yes | yes | yes | no | no | yes | n/a | no |
| C9 ESP32 reaction | part | part | part | part | yes | part | yes | yes | no | no | n/a |
| C10 Events | n/a | n/a | n/a | n/a | n/a | n/a | n/a | n/a | n/a | yes | n/a |
| A1 Chat | yes | no | no | yes | yes | yes | no | no | yes | yes | part |
| A2 Structured output | yes | no | no | no | yes | yes | no | no | yes | n/a | no |
| A3 Tool calling | yes | no | no | yes | yes | yes | no | no | yes | yes | no |
| A4 Agent loop | yes | no | no | yes | yes | yes | no | no | yes | yes | no |
| A5 One tool set | yes | yes | yes | yes | yes | yes | yes | yes | yes | yes | no |
| A6 Tool-calling model | no | no | no | no | yes | no | no | no | yes | no | no |
| A7 Model delivery | part | no | no | part | yes | part | no | no | yes | n/a | no |
| A8 Agent safety | yes | yes | yes | yes | yes | yes | yes | yes | yes | yes | no |
| F1 Navigation by capability | yes | yes | yes | yes | yes | yes | yes | yes | yes | yes | yes |
| F2 One camera page | yes | yes | yes | yes | yes | yes | yes | yes | yes | yes | no |
| F3 Translated, saved appearance | yes | yes | yes | yes | yes | yes | yes | yes | yes | yes | yes |
| F4 EP and model chip | yes | no | no | yes | yes | yes | no | no | yes | yes | no |
| F5 Model management | no | no | no | no | yes | no | no | no | yes | no | no |
| F6 Agent UI | yes | yes | yes | yes | yes | yes | yes | yes | yes | yes | no |
| F7 Shared status widgets | yes | yes | yes | yes | yes | yes | yes | yes | yes | yes | yes |
| F8 Accessibility | yes | yes | yes | yes | yes | yes | yes | yes | yes | yes | yes |

`yes` a test proves it, `part` a test proves part and a row closes the rest, `no` a row closes it, `n/a` approved as not applicable.

The rows that close the `part` and `no` cells:

- **LAI-H2**: A2 on Windows arm64
- **TP-W1.5**: C1 on Windows x64 NVIDIA, Windows x64 AMD, Linux x64 NVIDIA, Linux x64 AMD; C2 on Windows x64 NVIDIA, Windows x64 AMD, Linux x64 NVIDIA, Linux x64 AMD; C5 on Windows x64 NVIDIA, Windows x64 AMD, Linux x64 NVIDIA, Linux x64 AMD; C6 on Windows x64 NVIDIA, Windows x64 AMD, Linux x64 NVIDIA, Linux x64 AMD; C8 on Windows x64 NVIDIA, Windows x64 AMD, Linux x64 NVIDIA, Linux x64 AMD; A1 on Windows x64 NVIDIA, Windows x64 AMD, Linux x64 NVIDIA, Linux x64 AMD; A2 on Windows x64 NVIDIA, Windows x64 AMD, Linux x64 NVIDIA, Linux x64 AMD; A7 on Linux x64 AMD; F4 on Windows x64 NVIDIA, Windows x64 AMD, Linux x64 NVIDIA, Linux x64 AMD
- **TP-W2.1**: A7 on Windows x64 NVIDIA, Windows x64 AMD, Linux x64 NVIDIA
- **TP-W2.2**: A7 on Windows x64, Windows x64 NVIDIA, Windows x64 AMD, Windows arm64, Linux arm64, Linux x64 NVIDIA, Linux x64 AMD; F5 on Windows x64, Windows x64 NVIDIA, Windows x64 AMD, Windows arm64, Linux arm64, Linux x64 NVIDIA, Linux x64 AMD, ObservANT board page, Android arm64
- **TP-W2.4**: A1 on Android arm64; A2 on Android arm64; A3 on Android arm64; A4 on Android arm64; A7 on Android arm64; F4 on Android arm64; F6 on Android arm64
- **TP-W4.3**: C6 on Windows x64, Windows x64 NVIDIA, Windows x64 AMD
- **TP-W5.3**: C1 on Android arm64; C2 on Android arm64; C3 on Android arm64; C4 on Android arm64; C5 on Android arm64; C6 on Android arm64; C7 on Android arm64; C8 on Android arm64; F2 on Android arm64; F4 on Android arm64
- **TP-W5.4**: C1 on Linux arm64
- **TP-W5.7**: C9 on Windows x64, Windows x64 NVIDIA, Windows x64 AMD, Windows arm64, Linux arm64, ObservANT board page
- **TP-W5.9**: C6 on ObservANT board page
- **TP-W6.4**: A5 on Android arm64; A8 on Android arm64
- **TP-W6.6**: A6 on Windows x64, Windows x64 NVIDIA, Windows x64 AMD, Windows arm64, Linux arm64, Linux x64 NVIDIA, Linux x64 AMD, ObservANT board page, Android arm64
- **TP-W6.9**: A3 on Windows x64 NVIDIA, Windows x64 AMD, Linux x64 NVIDIA, Linux x64 AMD; A4 on Windows x64 NVIDIA, Windows x64 AMD, Linux x64 NVIDIA, Linux x64 AMD
- **TP-W8.5**: C9 on Web /app/
- **TP-W11.1**: C6 on Windows arm64, Linux arm64

Not applicable, with the approval:

- **C10** on Windows x64, Windows x64 NVIDIA, Windows x64 AMD, Windows arm64, Linux x64, Linux arm64, Linux x64 NVIDIA, Linux x64 AMD, Web /app/, Android arm64: events stay ObservANT-only (owner 2026-11-30, decision 3)
- **C8** on ObservANT board page: the Images page is hidden (owner 2026-12-08)
- **A2** on ObservANT board page: the AI page is hidden (owner 2026-12-08)
- **A7** on ObservANT board page: the AI page is hidden (owner 2026-12-08)
- **C9** on Android arm64: the board talks over a serial port, which phones lack (owner 2026-12-06)

<!-- parity-matrix:end -->

## Outside the matrix

- **Linux arm64 NVIDIA:** not supported (owner, 2026-11-30). It has no lane and no release.
- **The ObservANT boards** (Pi 3, 4, 5, Zero 2 W, riscv64) run the board page's column. Their package checks are in
  [The ObservANT package](observant-packaging.md#tests).
- **The ESP32 firmware** is a C9 peer, not an app target. `firmware.yml` builds it. That lane is started by hand
  until the CI image carries the toolchains.
- Hailo is experimental, as the owner decided. It gets a column once a device has run it; see
  [Hailo](platforms.md#hailo).
