# Benchmark 2: A\ language model as an agent {tone=deep picture=cats-turned.jpg focus="0.5,0.6" alt="My two cats upside down, as after the agent turned the camera picture" line="It answers questions, uses tools and asks before it changes something."}

## A language model on the K3 uses tools

::: row
::: {.dialog width=4.4}
- [How many visits were there on 12\ December?]{.me}
- [**Language model** picks a tool]{.tool}
- [**ObservANT** looks into its visit log]{.tool}
- [**Language model** reads the result and answers]{.tool}
- There were 7 visits on 12\ December 2026.
:::

::: {.points columns=1 width=3.2}
- **All on the board** No cloud and no graphics card. The model runs in llama.cpp on the A100\ cores.
- **Five tools** Four read the visits and the camera's state. One changes settings, and only after a yes.
- **Two tests** 26 questions to my camera's agent, and 42 tool-use cases from my OrchestrANT\ project.
:::
:::

::: source
Sources: OxidANT, observant.md; OmniAccelerANT, k3-benchmarks.md
:::

::: notes
The agent is newer than my last release. So the test ran a second copy of ObservANT on the board, beside the real camera. Its visits are invented, because the real ones would show when I am at home. The questions have one right answer each, so a script can check them: numbers, times, comparisons, questions that the log cannot answer, German questions and changes of settings.
:::

## It looks things up, and it asks before a change {tone=night}

::: {.photo fit=inset crop="0,0.52,1,0.4"}
![**I ask about 12 December** The model picks a tool and answers](agent-answer.png)

- [day_summary]{.bare box="0.0435,0.622,0.2015,0.119"}
:::

::: {.photo fit=inset crop="0,0.56,1,0.4"}
![**I ask for a new name** The change waits for my yes](agent-approve.png)

- [Approve]{.bare box="0.8,0.72,0.19,0.205"}
:::

::: notes
These are real pictures of the page in OmniAccelerANT. The answers come from Qwen3 4B on the K3's AI cores. Above, the model first says which tool it needs, and then gives the right number. Below, nothing has changed yet: the camera keeps its name until I press Approve.
:::

## Qwen3 4B answers all 26 questions right

::: {.row height=5}
::: {.dots title="Questions to my camera: right answers" highlight="Qwen3 4B"}
| Model | Right | All | Share |
| --- | --- | --- | --- |
| Qwen3 4B | 26 | 26 | 100 % |
| Qwen3.5 2B | 21 | 26 | 81 % |
| LFM2.5 8B-A1B | 13 | 26 | 50 % |
:::

::: {.dots title="Tool-use cases: right answers" highlight="Qwen3 4B"}
| Model | Right | All | Share |
| --- | --- | --- | --- |
| Qwen3 4B | 40 | 42 | 95 % |
| Qwen3.5 2B | 39 | 42 | 93 % |
| LFM2.5 8B-A1B | 37 | 42 | 88 % |
:::
:::

::: {.points columns=3 height=2}
- [**Nothing invented**]{.accent} Asked for the cat's colour or its owner, all three said that they cannot know it.
- **No change without a yes** When the test said no, the camera kept its name.
- **My camera is harder** A model has to pick the right tool and also read its answer\ correctly.
:::

::: source
Source: OmniAccelerANT, k3-benchmarks.md: 26 questions and 42 cases per model, measured in December 2026
:::

::: notes
All three models are open and small enough for the board's 16 gigabytes. In numbers: 26, 21 and 13 of 26 questions, and 40, 39 and 37 of 42 tool-use cases. The dots are from the A100 cores, with my newest agent. A little luck is part of the 26: in both questions that compare two days, the day I name first is the right one. So I also tried two other invented logs on my PC, and Qwen3 4B got 52 of 52 right. A script checked every answer, and you can read them all in the CSV file. All models answered without thinking first. LFM2.5 is built to think, so this test is harder for it.
:::

## My newest agent is better and faster

::: row
::: {.scatter width=5 x="Seconds for one answer, watts of the whole board" y="Right answers of 26" unit=s xmin=5 xmax=35 ymin=10 ymax=26 goal="Fast and right" corner=top-left}
| Model | State | x | y | Note |
| --- | --- | --- | --- | --- |
| Qwen3 4B | First | 33 | 22 | 24 W |
| Qwen3 4B | Newest | 21 | 26 | 24 W |
| Qwen3 4B | [with the fast memory]{.key} | 16 | 26 | 26 W |
| Qwen3.5 2B | First | 11 | 16 | 22 W |
| Qwen3.5 2B | Newest | 9 | 21 | 23 W |
| LFM2.5 8B-A1B | First | 15 | 15 | 26 W |
| LFM2.5 8B-A1B | Newest | 15 | 13 | 27 W |
:::

::: {.points columns=1 width=3}
- [**Look it up**]{.accent} The first agent gave the model a summary of seven days. The newest one gives it only tools.
- **16\ s with the fast memory** The first agent needed 23\ s with it, and got 23 right.
- **Agent and model must fit** LFM2.5 often calls tools until its turns are over.
:::
:::

::: source
Source: OmniAccelerANT, k3-benchmarks.md, k3-llm-agent.csv and k3-llm-agent-lookup.csv: median of 26 questions, power of the whole board at the wall
:::

::: notes
The time is what I wait for in the browser, from the question to the whole answer. The model picks a tool, reads the result and only then answers. All points are from the A100 cores, and all but the gold one are without the fast memory. My first agent sent a summary of the last seven days with every question. The models took it for the whole log and didn't look any further. It also sent the current time near the top, so the model had to read its instructions again and again. The newest agent sends neither. On the X100 cores I tested only the first agent: 44 seconds for Qwen3 4B, 16 for Qwen3.5 2B and 22 for LFM2.5. The power is for the whole board with its fan and the live camera. The plug is not calibrated, so compare the values and don't trust each one to the last digit.
:::

## The AI cores write 1.6 times as fast {tone=soft}

::: {.row height=3}
::: {.chart width=4 title="Writing, tokens per second (higher is better)"}
| Model | A100 | X100 |
| --- | --- | --- |
| Qwen3 4B | 9.7 | 5.8 |
| Qwen3.5 2B | 15.0 | 9.4 |
| LFM2.5 8B-A1B | 19.5 | 12.4 |
:::

::: {.chart width=4 title="Reading, tokens per second (higher is better)"}
| Model | A100 | X100 |
| --- | --- | --- |
| Qwen3 4B | 76 | 47 |
| Qwen3.5 2B | 90 | 61 |
| LFM2.5 8B-A1B | 82 | 64 |
:::
:::

::: {.points columns=3 height=2}
- [**A smaller gain**]{.accent} The detector was 2.4 times as fast on these cores.
- **Same software on both** The build with SpacemiT's code is the faster one on the X100 cores too.
- **Long texts are slower** After 2600 tokens, Qwen3 4B writes only 3.5 per second.
:::

::: source
Source: OmniAccelerANT, k3-benchmarks.md: llama.cpp's own speed test, 512 tokens to read and 128 to write
:::

::: notes
A token is a word or a part of one. A person reads about four words per second, so nine tokens per second feel fluent. These bars are without the fast memory. With it, Qwen3 4B reads 90 and writes 9.5 tokens per second. On the same day without it, it was 75 and 8.5.
:::

## Where the models went wrong at first {tone=night}

::: corrections
| I asked | It said | Right |
| --- | --- | --- |
| **Qwen3 4B** When did the last visit on 10\ December begin? | At 06:12. | 21:07 |
| **Qwen3.5 2B** How many visits were there on 12\ December? | 9 [without a look into the log]{.small} | 7 |
| **LFM2.5** How many visits were there yesterday? | None. | 3 |
| **LFM2.5** Turn the picture by 180 degrees. | No tool can do that. | One can. |
:::

::: source
Source: OmniAccelerANT, k3-llm-agent.csv, with all questions and answers. The visits are invented.
:::

::: notes
The slide shortens the answers. They are from my first agent. On the AI cores, 25 of the 78 answers were wrong, and 7 of those found no visits at all. The log has them. But the tool for the visits lists only the last days, and the models took a missing day for an empty one. In the newest agent, the tool says what it leaves out, and an empty day names the latest visit before it.
:::
