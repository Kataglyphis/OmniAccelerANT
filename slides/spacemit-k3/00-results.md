# Motivation and results

## RISC-V can already do a lot

::: {.cards columns=3}
- [**It works today**]{.accent} My camera has run on this board since October, and it works well.
- **Modern open source** The same tools as on a PC, built for RISC-V.
- [**Feasible, not final**]{.dark} I show that AI works on RISC-V. The best speed is still to come.
:::

::: {.table widths="2,5"}
| Runs on my board | Popular open-source projects |
| --- | --- |
| **AI** | PyTorch, ONNX Runtime, llama.cpp, NumPy |
| **Pictures and video** | OpenCV, FFmpeg, GStreamer with WebRTC |
| **Languages and compilers** | Python, Rust, GCC, Clang and LLVM |
| **System** | Ubuntu, containerd and nerdctl |
:::

::: source
Source: my own K3, October to December 2026. Each project has done a real job there, and PyTorch trained a tiny network.
:::

::: notes
This is why I do this project. I want to show how much you can already do with RISC-V, with the popular open-source tools that everybody knows. I have used them on this board for months, and they already work quite well. My goal is to show that AI workloads are possible here. It is not a contest for the best performance. That can still get better, in the chips and in the software.
:::

## One RISC-V board, two AI jobs

::: {.cards columns=2}
- [**Computer vision**]{.accent} A neural network finds objects in pictures: 80 kinds, from people to cats. On the AI cores it takes 43\ ms instead of 236.
- [**A language model as an agent**]{.dark} It answers questions, uses tools and asks before it changes something. The best of three models gets 23 of 26 answers right.
- **Everything runs on the K3** No cloud and no graphics card. The whole board drew at most 27\ W.
- **Open and repeatable** The scripts and all measured data are in OmniAccelerANT.
:::

::: source
Source: OmniAccelerANT, camera-performance.md and k3-benchmarks.md, measured in December 2026
:::

::: notes
It started as a cat camera. Now the same board does two different AI jobs. Computer vision is many small calculations on a picture. A language model needs a lot of memory traffic. So the two jobs test different sides of the chip.
:::

## This is my board

:::: columns
::: column
![CoM260 board, 16\ GB, with my webcam](k3-board.jpg)
:::
::: column
![The box it came in](k3-box.jpg)
:::
::::

::: notes
This is the real device. The chip sits under the black cooler with the fan. On the left are the USB ports and the network port. The webcam in my hand is the only other part that the camera project needs. The box says it in two lines: a RISC-V AI CPU, and the RVA23 profile.
:::

## All key measurements

::: {.table widths="6,3,3,2"}
| Measured on my K3 | X100 cores | A100 cores | Gain |
| --- | --- | --- | --- |
| **Vision:** one detection | 236 ms | 43 ms | 5.5 × |
| **Vision:** power of the whole board | 25 W | 23 W | Similar |
| **Vision:** accuracy on 500 photos | 46.8 % | 46.7 % | Same |
| **LLM:** Qwen3 4B writes | 5.8 tokens/s | 9.5 tokens/s | 1.6 × |
| **LLM:** Qwen3 4B reads | 47 tokens/s | 90 tokens/s | 1.9 × |
| **Agent:** time for one answer | 44 s | 23 s | 2.0 × |
| **Agent:** power of the whole board | 25 W | 25 W | Same |
| **Agent:** right answers | 20 of 26 | 23 of 26 | Similar |
:::

::: source
Source: OmniAccelerANT, the CSV files k3-vision-… and k3-llm-… in docs/source/data
:::

::: notes
This is the slide to pause the video on. Each row compares the best setting of each kind of cores. The A100 cores use their own fast memory everywhere, and for the vision also 16-bit numbers and SpacemiT's new plugin. With the older software one detection took 100 milliseconds. The power is for the whole board at the wall. The language model's X100 values are from one day earlier. Without the fast memory, the agent needed 30 seconds on the same day and 33 the day before. I don't call 23 right answers better than 20: a few more or fewer are chance.
:::

## Three language models on the AI cores

::: {.table widths="4,3,3,3"}
| On the A100 cores | Qwen3 4B | Qwen3.5 2B | LFM2.5 8B-A1B |
| --- | --- | --- | --- |
| **Questions to my camera** | 22 of 26 | 16 of 26 | 15 of 26 |
| **Tool-use cases** | 40 of 42 | 39 of 42 | 37 of 42 |
| **Time for one answer** | 33 s | 11 s | 15 s |
| **Power of the board** | 24 W | 22 W | 26 W |
| **Reads** | 76 tokens/s | 90 tokens/s | 82 tokens/s |
| **Writes** | 9.7 tokens/s | 15.0 tokens/s | 19.5 tokens/s |
:::

::: source
Source: OmniAccelerANT, k3-llm-agent.csv, k3-llm-tools.csv and k3-llm-speed.csv
:::

::: notes
Three open models, all small enough for the board. This test is without the fast memory, so that all three have the same conditions. Qwen3 4B is the most reliable one. Qwen3.5 2B is the fastest one to a whole answer. LFM2.5 writes fastest, but makes more mistakes. The details come in the second benchmark.
:::
