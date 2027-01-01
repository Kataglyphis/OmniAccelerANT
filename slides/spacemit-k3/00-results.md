# Motivation and results {tone=accent line="AI works on RISC-V. The best speed is still to come."}

## My cat camera at work {tone=night}

::: {.photo fit=wide}
![A replay of a real visit with invented times. Only the cat stays sharp, to protect my home](demo-cat.png)
:::

::: notes
The film shows my camera at the feeding through, and then its page. It is a replay of a real visit. The cat is enlarged and brighter, some parts are slower, and the times on the page are invented. This camera runs on a Raspberry Pi, with the same software as the K3. A filter blurs everything except the cat, because this is my home.
:::

## The K3 counts, stays honest and asks me first {tone=night}

::: {.photo fit=wide}
![Real time, no cuts: three prompts to Qwen3 4B](demo-chat.png)
:::

::: notes
This is a recording of the real page, in real time and without a cut. The film adds texts, zooms, an opening and an end. The camera's picture is moved beside the chat. Qwen3 4B runs on the K3's AI cores with the fast memory.

First I ask for two days together. The model only gets the last few days, and these two are not among them. It has five tools, and it picks day_summary: it gives a date and gets that day's figures. The log has 7 and 8 visits, so 15. The model decides what to look up, and my program delivers the numbers from the log.

Then I ask for the owner's name. No tool knows it, and the model says so. Then I want the picture turned. It asks for my approval, I press Approve, and the cats are upside down.

The visits are invented, and the picture is a photo whose background I replaced afterwards. The model had already read its instructions before the recording. On a fresh start the first word takes about 15 seconds. This is a newer version of the agent, which is not released yet.
:::

## The numbers behind the video

::: {.stats columns=4 height=2}
- [**8.6\ tokens/s**]{.accent} Writing speed in the video
- **1 to 4\ s** From my prompt to the first word
- **26\ W** The whole board, in the same test
- **26\ of\ 26** Right answers of my newest agent
:::

::: {.table widths="3,7" height=3}
| What I used | |
| --- | --- |
| **Model** | Qwen3 4B Instruct 2507: 4 billion parameters, 4-bit (Q4_0), 2.4 GB |
| **Software** | llama.cpp with SpacemiT's code for the AI cores |
| **Hardware** | SpacemiT K3 with 16 GB: 8 A100 cores and their fast memory |
| **Agent** | ObservANT from OxidANT: 4 tools that read, 1 that changes settings |
| **Whole answers** | 34 s for two days, 6 s for the owner, 4 s until it asks for my yes |
:::

::: source
Source: llama.cpp's log of this recording; OmniAccelerANT, k3-llm-agent-lookup.csv, measured in December 2026
:::

::: notes
These numbers belong to the video. The speed and the times are from llama.cpp's own log of exactly this recording. The power and the right answers are from the test with 26 questions, with the same model and the fast memory, and with my newest agent. The agent in the video is one version older. In llama.cpp's own speed test the model writes 9.5 and reads 90 tokens per second. In the chat it is a little slower, because the text is longer. The first word came after 1 to 4 seconds because the model already knew its instructions. After a fresh start it takes 15.
:::

## RISC-V can already do a lot

::: {.wall height=2}
- **AI** PyTorch, ONNX Runtime, llama.cpp, NumPy
- **Pictures and video** OpenCV, FFmpeg, GStreamer [with WebRTC]{.light}
- **Languages and compilers** Python, Rust, GCC, Clang, LLVM
- **System** Ubuntu, containerd, nerdctl
:::

::: {.band tone=accent}
::: row
::: {.points width=272}
- [My camera has run on this board since October, and it works well.]{.lead}
:::

::: {.points width=150}
- **Modern open source** The same tools as on a PC, built for RISC-V. They all run on my\ board.
:::

::: {.points width=161}
- **Feasible, not final** I show that AI works on RISC-V. The best speed is still to come.
:::
:::
:::

::: source
Source: my own K3, October to December 2026. Each project has done a real job there, and PyTorch trained a tiny network.
:::

::: notes
This is why I do this project. I want to show how much you can already do with RISC-V, with the popular open-source tools that everybody knows. I have used them on this board for months, and they already work quite well. My goal is to show that AI workloads are possible here. It is not a contest for the best performance. That can still get better, in the chips and in the software.
:::

## One RISC-V board, two AI jobs {tone=night}

::: {.row height=3}
::: {.photo width=2.6 focus="0.5,0.35"}
![](cats-found.jpg){alt="Two cats in the frames that the detector drew around them"}
:::

::: {.hero width=4.3}
# 43\ ms

**Computer vision** A neural network finds objects in pictures: 80 kinds, from people to cats. On the AI cores it takes 43\ ms instead of 236.
:::

::: {.band tone=deep width=5.2}
::: hero
# 26\ of\ 26

**A language model as an agent** It answers questions, uses tools and asks before it changes something. The best of three models gets all 26 answers right.
:::
:::
:::

::: row
::: {.points width=825}
- **Everything runs on the K3** No cloud and no graphics card. The whole board drew at most 27\ W.
:::

::: {.points width=529}
- **Open and repeatable** The scripts and all measured data are in OmniAccelerANT.
:::
:::

::: source
Source: OmniAccelerANT, camera-performance.md and k3-benchmarks.md, measured in December 2026
:::

::: notes
It started as a cat camera. Now the same board does two different AI jobs. Computer vision is many small calculations on a picture. A language model needs a lot of memory traffic. So the two jobs test different sides of the chip.
:::

## This is my\ board {tone=night}

::: row
::: {.photo fit=inset width=2}
![The box it came in](k3-box.jpg)
:::

::: {.photo width=4 scrim=left}
![CoM260 board, 16\ GB, with my webcam](k3-board.jpg)

- [USB and network]{box="0.3,0.213,0.262,0.445"}
- [SpacemiT K3]{box="0.574,0.225,0.35,0.605"}
:::
:::

::: notes
This is the real device. The chip sits under the black cooler with the fan. In the other frame are the USB ports and the network port. The webcam in my hand is the only other part that the camera project needs. The box says it in two lines: a RISC-V AI CPU, and the RVA23 profile.
:::

## All key measurements

::: {.table widths="6,3,3,2" emphasis=4}
| Measured on my K3 | **X100 cores** | **A100 cores** | Gain |
| --- | --- | --- | --- |
| **Vision:** one detection | 236 ms | 43 ms | 5.5 × |
| **Vision:** power of the whole board | 25 W | 23 W | Similar |
| **Vision:** accuracy on 500 photos | 46.8 % | 46.7 % | Same |
| **LLM:** Qwen3 4B writes | 5.8 tokens/s | 9.5 tokens/s | 1.6 × |
| **LLM:** Qwen3 4B reads | 47 tokens/s | 90 tokens/s | 1.9 × |
| **First agent:** time for one answer | 44 s | 23 s | 2.0 × |
| **First agent:** power of the whole board | 25 W | 25 W | Same |
| **First agent:** right answers | 20 of 26 | 23 of 26 | Similar |
:::

::: source
Source: OmniAccelerANT, the CSV files k3-vision-… and k3-llm-… in docs/source/data
:::

::: notes
This is the slide to pause the video on. Each row compares the best setting of each kind of cores. The A100 cores use their own fast memory everywhere, and for the vision also 16-bit numbers and SpacemiT's new plugin. With the older software one detection took 100 milliseconds. The power is for the whole board at the wall. The language model's X100 values are from one day earlier. Without the fast memory, the agent needed 30 seconds on the same day and 33 the day before. I don't call 23 right answers better than 20: a few more or fewer are chance. I tested only my first agent on both kinds of cores. The newest one gets 26 of 26 on the A100 cores and needs 16 seconds.
:::

## Three language models on the AI cores

::: {.table widths="4,3,3,3"}
| On the A100 cores | **Qwen3 4B** | **Qwen3.5 2B** | **LFM2.5 8B-A1B** |
| --- | --- | --- | --- |
| **Questions to my camera** | **26 of 26** | 21 of 26 | 13 of 26 |
| **Tool-use cases** | **40 of 42** | 39 of 42 | 37 of 42 |
| **Time for one answer** | 21 s | **9 s** | 15 s |
| **Power of the board** | 24 W | **23 W** | 27 W |
| **Reads** | 76 tokens/s | **90 tokens/s** | 82 tokens/s |
| **Writes** | 9.7 tokens/s | 15.0 tokens/s | **19.5 tokens/s** |
| **Reads with the fast memory** | 92 tokens/s | 98 tokens/s | **119 tokens/s** |
| **Writes with the fast memory** | 10.9 tokens/s | 16.5 tokens/s | **21.4 tokens/s** |
:::

::: source
Source: OmniAccelerANT, the files k3-llm-*.csv. The two rows with the fast memory are from another day
:::

::: notes
Three open models, all small enough for the board. The first six rows are without the fast memory. The last two rows are with it, from another day, so compare them with care. On that day I measured the speed of all three models again, with and without the fast memory. It helps LFM2.5 most: it reads 43 percent faster. I also repeated the detector in four rounds. With the plugin and the fast memory it took 42 milliseconds every time, after 43 on the first day. The language models came out within 15 percent of the first day. Qwen3 4B is the most reliable one. Qwen3.5 2B is the fastest one to a whole answer. LFM2.5 writes fastest, but makes more mistakes. The details come in the second benchmark.
:::
