# The chip

## The K3 is the SoC, the X100 its CPU core

::: {.cards columns=4}
- [**8 × X100**]{.accent span=2} General-purpose cores: RVA23, four instructions per cycle, out of order. Two clusters with 8\ MB of L2 cache in total.
- [**8 × A100**]{.dark span=2} AI cores: 1024-bit vectors and SpacemiT's own AI instructions, rated at 60 TOPS.
- **Memory** 64-bit LPDDR5 at 6400 Mbps, up to 32\ GB and 51\ GB/s
- **Graphics** Vulkan\ 1.3, OpenCL\ 3.0 and OpenGL\ ES\ 3.2
- **Video** 4K at 180\ fps decoding, 90\ fps encoding
- **Links** 8 lanes of PCIe 3.0, four USB 3.0 ports, four Ethernet MACs
:::

::: source
Source: SpacemiT K3 datasheet V1.12, 8 December 2026
:::

::: notes
The product page I link to describes the X100, which is a CPU core. The chip on my board is the K3. It has eight X100 cores for ordinary software and eight A100 cores for AI. The datasheet gives a power budget of 15 to 25 watts.
:::

## The X100 runs all of our code

::: {.stats columns=4}
- [**4**]{.accent} instructions issued per cycle, out of order
- **12** pipeline stages
- **256 bit** vector registers, RVV 1.0
- **2 × 64 KB** first-level cache per core
:::

::: {.cards columns=3}
- **RVA23 profile** Vectors and virtualization are part of the profile, so Linux can rely on them.
- **Virtualization** Covers the CPU, memory, interrupts and I/O. SpacemiT calls it a first for RISC-V.
- **Open roots** A modified version of the open-source OpenC910 core.
:::

::: source
Sources: spacemit.com, X100 product page; K3 datasheet V1.12
:::

::: notes
RVA23 is the profile that matters for software: a distribution can now assume a vector unit. The claim of being the first RISC-V core with full virtualization is SpacemiT's own.
:::

## The X100 and the A100 split the work

::: {.table widths="3,4,4"}
| | X100 | A100 |
| --- | --- | --- |
| Made for | General software | AI models |
| Vector length | 256 bit | 1024 bit |
| L1 cache per core | 64 KB + 64 KB | 32 KB + 32 KB |
| L2 cache per cluster | 4 MB | 1 MB, plus 1.5 MB scratchpad |
| Hypervisor extension | Yes | No |
| In OmniAccelerANT | Runs everything | Measured, not used yet |
:::

::: source
Source: K3 datasheet V1.12, sections 2.1.1 and 2.1.2
:::

::: notes
Both core types are RISC-V CPUs with the standard vector extension, so the A100 is not a separate accelerator with its own toolchain. The last row is the honest one: today the project uses half of the chip's cores. The other half has been measured, and the result comes later.
:::

## The fast memory is small, but very close

::: {.stats columns=4}
- [**3 MB**]{.accent} fast memory in all eight A100 cores together
- **1.5 MB** for each group of four cores
- **16 GB** normal memory on my board
- **2.4 GB** my language model, 800 times too big for it
:::

::: {.cards columns=3}
- [**Like a worktop**]{.accent} Normal memory is the pantry. The fast memory is the worktop: small, but everything on it is at hand.
- **Piece by piece** The software puts the part that it needs next on the worktop. So the model does not have to fit.
- [**It pays off**]{.dark} My detector needs 43 instead of 59\ ms. ResNet-50 needs 11.6 instead of 33\ ms.
:::

::: source
Sources: K3 datasheet V1.12; spacemit-tcm-smi on my board, 8 blocks of 384 KB; OmniAccelerANT, camera-performance.md
:::

::: notes
The technical name is TCM, tightly coupled memory, or scratchpad. A cache fills itself. This memory does not: the software has to decide what goes in. That is why it needs a small library from SpacemiT. Without the library everything still runs, only slower, and there is no warning.
:::

## Three headline numbers need a footnote

::: row
::: {.chart width=5 title="7-Zip, one thread, MIPS (higher is better)" highlight="SpacemiT K3"}
| Board | MIPS |
| --- | --- |
| Raspberry Pi 5 | 3136 |
| SpacemiT K3 | 2736 |
:::

::: {.cards columns=1 width=4}
- **Clock** 2.5, 2.4 and 2.2\ GHz all appear. The newest datasheet says 2.2.
- **60 TOPS** Counts INT4 with sparse weights, on the A100 cores only.
- [**“Like a Cortex-A76”**]{.accent} On one thread the K3 is 13\ % slower than a Pi\ 5, which has that core. With all cores it is almost twice as fast.
:::
:::

::: source
Sources: spacemit.com; K3 datasheet V1.12; 7-Zip by CNX Software: chart of 23 January 2026, all cores of 21 June 2026
:::

::: notes
The X100 page says 2.5 GHz, the K3 page 2.4, and the datasheet lowered it to 2.2 on 8 December 2026. The 7-Zip run used a K3 server that SpacemiT provided, at 2.4 GHz, so a 2.2 GHz board would be a little slower. With all cores the K3 has eight X100 cores at work and the Pi 5 has four.
:::
