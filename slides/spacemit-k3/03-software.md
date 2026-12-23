# The software {tone=accent line="The same tools as on a PC, built for RISC-V."}

## One image tag runs on every board {tone=soft}

::: {.path height=2}
1. **Cross-build** An amd64 host compiles the riscv64 image.
2. [**Publish**]{split="amd64,arm64,riscv64"} One tag, `:latest`, holds amd64, arm64 and riscv64.
3. [**Pull on the K3**]{.key} The board picks its own architecture.
4. **Build there** The Rust service compiles in minutes on 8 cores.
:::

::: points
- **Media** The image brings GStreamer with its WebRTC sink.
- **Inference** ONNX Runtime is built with vector code.
- **Vision** OpenCV uses its RISC-V vector layer.
:::

::: source
Sources: OmniAccelerANT, camera-webrtc.md; ANTfrastructure, riscv64-rva23-baseline.md
:::

::: notes
The Raspberry Pi 4 and 5 run the same tag. The board needs no special SDK: everything in the image is a riscv64 build from ANTfrastructure.
:::

## Vector code needs more than a compiler flag

The compiler default covers C and C++. These projects also have a switch of their own.

::: {.table widths="2,4,3"}
| Project | Switch for riscv64 | Without it |
| --- | --- | --- |
| GCC | `--with-arch=rv64gcv…` | Scalar code everywhere |
| OpenCV | `CPU_BASELINE=RVV`, `WITH_HAL_RVV=ON` | Scalar kernels |
| ONNX Runtime | `onnxruntime_USE_RVV=ON` | Scalar kernels |
| Rust | `target-feature=+v,+zvl128b` | Scalar code |
| gst-plugins-rs | A patch that keeps RUSTFLAGS | The Rust switch is lost |
:::

::: source
Source: ANTfrastructure, riscv64-rva23-baseline.md. A smoke test reads the shipped libraries and fails without vectors.
:::

::: notes
Ubuntu 26.04 already needs a vector unit for its own C library. So building our libraries without vectors gave up speed and won no compatibility.
:::
