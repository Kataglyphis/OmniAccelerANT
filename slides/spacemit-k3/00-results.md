# The results

## One RISC-V board, two AI jobs

::: {.cards columns=2}
- [**Computer vision**]{.accent} A neural network finds objects in pictures: 80 kinds, from people to cats. On the AI cores it takes 43\ ms instead of 236.
- [**A language model as an agent**]{.dark} It answers questions, uses tools and asks before it changes something. The best of three models gets 22 of 26 answers right.
- **Everything runs on the K3** No cloud and no graphics card. The whole board drew at most 26\ W.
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
| **Vision:** energy for one detection | 5.9 J | 1.0 J | 5.8 × |
| **Vision:** accuracy on 500 photos | 46.8 % | 46.7 % | Same |
| **LLM:** Qwen3 4B writes | 5.8 tokens/s | 9.7 tokens/s | 1.7 × |
| **LLM:** Qwen3 4B reads | 47 tokens/s | 76 tokens/s | 1.6 × |
| **Agent:** time for one answer | 44 s | 33 s | 1.3 × |
| **Agent:** energy for one answer | 1117 J | 790 J | 1.4 × |
| **Agent:** right answers | 20 of 26 | 22 of 26 | Same |
:::

::: source
Source: OmniAccelerANT, k3-vision-speed.csv, k3-vision-plugin.csv, k3-llm-speed.csv and k3-llm-agent.csv
:::

::: notes
This is the slide to pause the video on. The vision row compares the best setting of each kind of cores. The A100 cores use 16-bit numbers, SpacemiT's new plugin and their own fast memory there. With the older software it was 100 milliseconds. The energy is for the whole board at the wall. I count 20 and 22 right answers as the same, because one or two more or fewer are chance.
:::

## Three language models on the AI cores

::: {.table widths="4,3,3,3"}
| On the A100 cores | Qwen3 4B | Qwen3.5 2B | LFM2.5 8B-A1B |
| --- | --- | --- | --- |
| **Questions to my camera** | 22 of 26 | 16 of 26 | 15 of 26 |
| **Tool-use cases** | 40 of 42 | 39 of 42 | 37 of 42 |
| **Time for one answer** | 33 s | 11 s | 15 s |
| **Energy for one answer** | 790 J | 236 J | 393 J |
| **Reads** | 76 tokens/s | 90 tokens/s | 82 tokens/s |
| **Writes** | 9.7 tokens/s | 15.0 tokens/s | 19.5 tokens/s |
:::

::: source
Source: OmniAccelerANT, k3-llm-agent.csv, k3-llm-tools.csv and k3-llm-speed.csv
:::

::: notes
Three open models, all small enough for the board. Qwen3 4B is the most reliable one. Qwen3.5 2B is the fastest one to a whole answer. LFM2.5 writes fastest, but makes more mistakes. The details come in the second benchmark.
:::
