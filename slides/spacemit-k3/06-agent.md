# Benchmark 2: A language model as an agent

## A language model on the K3 uses tools

::: flow
1. **Question** “How many visits were there yesterday?”
2. **Language model** picks a tool
3. [**ObservANT**]{.accent} looks into its visit log
4. **Language model** reads the result and answers
5. **I approve** before anything changes
:::

::: {.cards columns=3}
- **All on the board** No cloud and no graphics card. The model runs in llama.cpp on the A100 cores.
- **Five tools** Four read the visits and the camera's state. One changes settings, and only after a yes.
- **Two tests** 26 questions to my camera's agent, and 42 tool-use cases from my OrchestrANT project.
:::

::: source
Sources: OxidANT, observant.md; OmniAccelerANT, k3-benchmarks.md
:::

::: notes
The agent is newer than my last release. So the test ran a second copy of ObservANT on the board, beside the real camera. Its visits are invented, because the real ones would show when I am at home. The questions have one right answer each, so a script can check them: numbers, times, comparisons, questions that the log cannot answer, German questions and changes of settings.
:::

## It looks things up, and it asks before a change

:::: columns
::: column
I ask about 12 December

![The model picks a tool and answers](agent-answer.png)
:::
::: column
I ask for a new name

![The change waits for my yes](agent-approve.png)
:::
::::

::: notes
These are real pictures of the page in OmniAccelerANT. The answers come from Qwen3 4B on the K3's AI cores. On the left the model first says which tool it needs, and then gives the right number. On the right nothing has changed yet: the camera keeps its name until I press Approve.
:::

## The K3 counts, stays honest and asks me first

![Real time, no cuts: three prompts to Qwen3 4B](demo-chat.png)

::: notes
This is a recording of the real page, in real time and without a cut. The camera's picture is moved beside the chat. Qwen3 4B runs on the K3's AI cores with the fast memory.

First I ask for two days together. The model cannot see the visit log. It has five tools, and it picks day_summary: it gives a date and gets that day's figures. The log has 7 and 8 visits, so 15. The model decides what to look up, and my program delivers the real numbers.

Then I ask for the owner's name. No tool knows it, and the model says so. Then I want the picture turned. It asks for my approval, I press Approve, and the cats are upside down.

The visits are invented, and the picture is a photo. The model had already read its instructions before the recording. On a fresh start the first word takes about 15 seconds. This is a newer version of the agent, which is not released yet.
:::

## The numbers behind the video

::: {.cards columns=4 height=2}
- [**8.6 tokens/s**]{.accent} Writing speed in the video
- [**1 to 4\ s**]{.accent} From my prompt to the first word
- [**25\ W**]{.accent} The whole board, in the agent's test
- [**23 of 26**]{.accent} Right answers in the agent's test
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
Source: llama.cpp's log of this recording; OmniAccelerANT, k3-llm-agent-scratch-memory.csv, measured in December 2026
:::

::: notes
These numbers belong to the video. The speed and the times are from llama.cpp's own log of exactly this recording. The power and the right answers are from the test with 26 questions, on the same day and with the same model and the fast memory, but with the agent before its latest change. In llama.cpp's own speed test the model writes 9.5 and reads 90 tokens per second. In the chat it is a little slower, because the text is longer. The first word came after 1 to 4 seconds because the model already knew its instructions. After a fresh start it takes 15.
:::

## Qwen3 4B answers 22 of 26 questions right

::: row
::: {.chart width=5 title="Right answers in % (higher is better)"}
| Model | Questions to my camera | Tool-use cases |
| --- | --- | --- |
| Qwen3 4B | 85 | 95 |
| Qwen3.5 2B | 62 | 93 |
| LFM2.5 8B-A1B | 58 | 88 |
:::

::: {.cards columns=1 width=3}
- [**Nothing invented**]{.accent} Asked for the cat's colour or its owner, all three said that they cannot know it.
- **No change without a yes** When the test said no, the camera kept its name.
- **My camera is harder** A model has to pick the right tool and also read its answer correctly.
:::
:::

::: source
Source: OmniAccelerANT, k3-benchmarks.md: 26 questions and 42 cases per model, measured in December 2026
:::

::: notes
All three models are open and small enough for the board's 16 gigabytes. In numbers: 22, 16 and 15 of 26 questions, and 40, 39 and 37 of 42 tool-use cases. The bars are from the A100 cores. On the X100 cores the models got 20, 17 and 15 of the 26 questions right. One or two more or fewer are chance: the prompt holds the current time, so no two runs are the same. A script checked every answer, and you can read them all in the CSV file. All models answered without thinking first. LFM2.5 is built to think, so this test is harder for it.
:::

## The most reliable model is the slowest

::: {.row height=3}
::: {.chart width=4 title="Time per question, s (lower is better)"}
| Model | A100 | X100 |
| --- | --- | --- |
| Qwen3 4B | 33 | 44 |
| Qwen3.5 2B | 11 | 16 |
| LFM2.5 8B-A1B | 15 | 22 |
:::

::: {.chart width=4 title="Power of the whole board, W (lower is better)"}
| Model | A100 | X100 |
| --- | --- | --- |
| Qwen3 4B | 24 | 25 |
| Qwen3.5 2B | 22 | 24 |
| LFM2.5 8B-A1B | 26 | 25 |
:::
:::

::: {.cards columns=3 height=2}
- [**The AI cores save time**]{.accent} An answer takes 25 to 32\ % less time than on the X100 cores.
- **23\ s with the fast memory** Qwen3 4B needed 30\ s without it on the same day.
- **15\ s are my fault** Most questions made the model read its instructions again. The next version fixes that.
:::

::: source
Source: OmniAccelerANT, k3-benchmarks.md: median of 26 questions, power of the whole board at the wall
:::

::: notes
The time is what I wait for in the browser, from the question to the whole answer. The model picks a tool, reads the result and only then answers. LFM2.5 has 8 billion parameters, but it uses only some of them for each word, so it is fast. About the 15 seconds: the current time stands near the top of my prompt, and llama.cpp can keep a text only up to its first change. Question 17 took 30 seconds. Question 18 came within the same minute and took 7. The charts are without the fast memory, so that all three models have the same conditions. With it, Qwen3 4B got 23 of 26 right, at 25 watts. The power is for the whole board with its fan and the live camera. The plug is not calibrated, so compare the bars and don't trust each value to the last digit.
:::

## The AI cores write 1.6 times as fast

::: {.row height=3}
::: {.chart width=4 title="Reading, tokens per second (higher is better)"}
| Model | A100 | X100 |
| --- | --- | --- |
| Qwen3 4B | 76 | 47 |
| Qwen3.5 2B | 90 | 61 |
| LFM2.5 8B-A1B | 82 | 64 |
:::

::: {.chart width=4 title="Writing, tokens per second (higher is better)"}
| Model | A100 | X100 |
| --- | --- | --- |
| Qwen3 4B | 9.7 | 5.8 |
| Qwen3.5 2B | 15.0 | 9.4 |
| LFM2.5 8B-A1B | 19.5 | 12.4 |
:::
:::

::: {.cards columns=3 height=2}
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

## Where the models go wrong

::: {.table widths="2,4,4,2"}
| Model | I asked | It said | Right |
| --- | --- | --- | --- |
| Qwen3 4B | When did the last visit on 10 December begin? | At 06:12. | 21:07 |
| Qwen3.5 2B | How many visits were there on 12 December? | 9, without a look into the log. | 7 |
| LFM2.5 | How many visits were there yesterday? | None. | 3 |
| LFM2.5 | Turn the picture by 180 degrees. | No tool can do that. | One can. |
:::

::: source
Source: OmniAccelerANT, k3-llm-agent.csv, with all questions and answers
:::

::: notes
The table shortens the answers. On the AI cores, 25 of the 78 answers were wrong, and 7 of those found no visits at all. The log has them. But the tool for the visits lists only the last days, and the models took a missing day for an empty one. That is my homework: the tool has to say what it leaves out.
:::
