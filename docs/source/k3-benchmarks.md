# The SpacemiT K3's two benchmarks

A SpacemiT K3 has eight X100 cores for ordinary software and eight A100 cores for AI. Two benchmarks compare them with
this project's own work, and anyone with a K3 can repeat both:

- **Computer vision**: ObservANT's detector looks for cats.
  [camera-performance.md](camera-performance.md#the-k3s-ai-cores) has its speed, energy and accuracy.
- **A language model as an agent**: ObservANT answers questions about the visits and changes its settings. This page has
  the right answers, the time and the energy per question.

All values come from one K3 CoM260 with 16 GB and Ubuntu 26.04. Its live camera kept running on the X100 cores. ObservANT
itself does not use the A100 cores yet. A [slide deck](project-operations.md#slide-decks) shows both benchmarks.

## The measured data

Each table on both pages comes from a CSV file:

| File | One row is |
| --- | --- |
| [k3-vision-speed.csv](data/k3-vision-speed.csv) | A model with a number of threads: time, power, energy and heat |
| [k3-vision-plugin.csv](data/k3-vision-plugin.csv) | SpacemiT's old or new software: time, power and energy |
| [k3-vision-repeat.csv](data/k3-vision-repeat.csv) | The same on another day, with a row for each round |
| [k3-vision-accuracy.csv](data/k3-vision-accuracy.csv) | A model on one kind of cores: accuracy on 500 pictures |
| [k3-llm-scratch-memory.csv](data/k3-llm-scratch-memory.csv) | A speed test with or without the A100 cores' scratch memory |
| [k3-llm-repeat.csv](data/k3-llm-repeat.csv) | The speed of all three models on one other day |
| [k3-llm-agent-scratch-memory.csv](data/k3-llm-agent-scratch-memory.csv) | The same questions with or without the scratch memory |
| [k3-llm-agent.csv](data/k3-llm-agent.csv) | A question to ObservANT, with the right answer and the model's own |
| [k3-llm-agent-lookup.csv](data/k3-llm-agent-lookup.csv) | The same questions to the newer agent, which looks everything up |
| [k3-llm-tools.csv](data/k3-llm-tools.csv) | A tool-use case of OrchestrANT |
| [k3-llm-speed.csv](data/k3-llm-speed.csv) | Reading or writing with a model: tokens per second and energy |

After a new measurement, replace the file and print its table with `bench_table.py FILE.csv`. `test-k3-bench.py` fails
when a page and its file differ.

## A language model as an agent

ObservANT answers questions about the visits and changes its own settings on request. A language model does this in a
loop: it picks a tool, ObservANT runs it, and the model reads the result. A change waits for a person's yes. Here the
model runs on the K3 too, in llama.cpp's server.

The three models are Q4_0 files:
[Qwen3 4B](https://huggingface.co/unsloth/Qwen3-4B-Instruct-2507-GGUF) (Instruct 2507),
[Qwen3.5 2B](https://huggingface.co/unsloth/Qwen3.5-2B-GGUF) and
[LFM2.5 8B-A1B](https://huggingface.co/LiquidAI/LFM2.5-8B-A1B-GGUF).

### Questions to ObservANT

`agent_bench.py` asks 26 questions about an invented visit log and checks every answer against that log. The questions
ask for counts, times and comparisons, for facts that the log cannot hold, and for changes of settings. Three of them are
in German:

| Model | Cores | Right answers | Time per question | Energy per question |
| --- | --- | --- | --- | --- |
| Qwen3 4B | A100 | 22 of 26 | 33 s | 790 J |
| Qwen3 4B | X100 | 20 of 26 | 44 s | 1117 J |
| Qwen3.5 2B | A100 | 16 of 26 | 11 s | 236 J |
| Qwen3.5 2B | X100 | 17 of 26 | 16 s | 394 J |
| LFM2.5 8B-A1B | A100 | 15 of 26 | 15 s | 393 J |
| LFM2.5 8B-A1B | X100 | 15 of 26 | 22 s | 544 J |

- Time and energy are medians of the 26 questions. A few long answers pull the mean up: for Qwen3 4B it is 38 s on the
  A100 cores and 57 s on the X100 cores.
- 26 questions are few. For 22 right answers, the 95 % range is 66 to 94 %.
- Qwen3 4B gives the most right answers. It needs about three times as long as Qwen3.5 2B, and about three times the
  energy.
- On the A100 cores an answer takes 25 to 32 % less time and 28 to 40 % less energy than on the X100 cores.
- One or two more or fewer right answers are noise. ObservANT asks with temperature 0, but its instructions hold the
  current time, so no two runs get the same text.
- Most questions make Qwen3 4B read its instructions again, and that takes 15 s on the A100 cores. ObservANT writes the
  current minute in front of the tools, and llama.cpp keeps a text only up to its first change. Question 18 came in the
  same minute as question 17: it took 7 s instead of 30 s.
- LFM2.5 8B-A1B writes fastest. It is built to think before it answers, and here it had to answer at once. Sometimes it
  wrote its plan as text and called no tool.
- 7 of the 25 wrong answers on the A100 cores found no visits, although the log has them. The tool `visits` lists only
  the last days, in steps of 24 hours. The models take a day that is missing there for a day without visits.
- No model invented a colour, a temperature or a name. No setting changed without a yes.
- A right answer can still be a guess. Qwen3.5 2B named the right one of two days without a look at the log.

### Tool calls

OrchestrANT's `bench_tools.py` checks 42 cases: the right tool, the right arguments, and no tool where none is needed:

| Model | Cores | Right tool calls | Time per call |
| --- | --- | --- | --- |
| Qwen3 4B | A100 | 40 of 42 | 5.4 s |
| Qwen3.5 2B | A100 | 39 of 42 | 2.7 s |
| LFM2.5 8B-A1B | A100 | 37 of 42 | 7.5 s |

### Speed of the language models

`llama-bench` reads 512 tokens and writes 128 with eight threads, two runs of each after a warm-up:

| Model | llama.cpp | Cores | Reads | Writes | Energy per written token |
| --- | --- | --- | --- | --- | --- |
| Qwen3 4B | llama-ai | A100 | 76 tokens/s | 9.7 tokens/s | 2.5 J |
| Qwen3 4B | llama-ai | X100 | 47 tokens/s | 5.8 tokens/s | 4.1 J |
| Qwen3.5 2B | llama-ai | A100 | 90 tokens/s | 15.0 tokens/s | 1.5 J |
| Qwen3.5 2B | llama-ai | X100 | 61 tokens/s | 9.4 tokens/s | 2.5 J |
| Qwen3.5 2B | llama-rvv | X100 | 34 tokens/s | 8.9 tokens/s | 2.8 J |
| LFM2.5 8B-A1B | llama-ai | A100 | 82 tokens/s | 19.5 tokens/s | 1.2 J |
| LFM2.5 8B-A1B | llama-ai | X100 | 64 tokens/s | 12.4 tokens/s | 1.9 J |

- On the A100 cores the models write about 1.6 times as fast and use about 40 % less energy per token. The detector gains
  more: it is 2.4 times as fast.
- `llama-ai` is also the faster build on the X100 cores, so both kinds of cores run it here. The table has one row with
  the plain build `llama-rvv` for comparison.
- The longer the text, the slower a model writes. On the A100 cores Qwen3 4B starts with 9.7 tokens/s. In the agent's
  test it writes 5.7 tokens/s after 1100 tokens and 3.5 after 2600.

With SpacemiT's `libspine_tcm.so` in `LD_LIBRARY_PATH`, llama.cpp uses the A100 cores' scratch memory (`+TCM`). These runs
are from another day:

| Model | llama.cpp | Cores | Reads | Writes | Energy per written token |
| --- | --- | --- | --- | --- | --- |
| Qwen3 4B | llama-ai+TCM | A100 | 90 tokens/s | 9.5 tokens/s | 2.8 J |
| Qwen3 4B | llama-ai | A100 | 75 tokens/s | 8.5 tokens/s | 3.0 J |
| Qwen3.5 2B | llama-ai+TCM | A100 | 94 tokens/s | 14.7 tokens/s | 1.7 J |

- Qwen3 4B reads 19 % and writes 11 % faster with it. On this day the board wrote 12 % slower than in the table above,
  so compare only runs of one day.
- llama.cpp's [own table](https://github.com/ggml-org/llama.cpp/blob/master/docs/build-riscv64-spacemit.md) has 79.7 and
  11.3 tokens/s for Qwen3 4B, with 128 tokens to read. The agent's test above ran without the memory.

All three models ran again on one other day, with and without the scratch memory:

| Model | llama.cpp | Cores | Reads | Writes | Energy per written token |
| --- | --- | --- | --- | --- | --- |
| Qwen3 4B | llama-ai+TCM | A100 | 92 tokens/s | 10.9 tokens/s | 2.3 J |
| Qwen3 4B | llama-ai | A100 | 76 tokens/s | 9.6 tokens/s | 2.6 J |
| Qwen3 4B | llama-ai | X100 | 50 tokens/s | 6.0 tokens/s | 3.9 J |
| Qwen3.5 2B | llama-ai+TCM | A100 | 98 tokens/s | 16.5 tokens/s | 1.5 J |
| Qwen3.5 2B | llama-ai | A100 | 90 tokens/s | 14.9 tokens/s | 1.6 J |
| Qwen3.5 2B | llama-ai | X100 | 63 tokens/s | 9.8 tokens/s | 2.4 J |
| LFM2.5 8B-A1B | llama-ai+TCM | A100 | 119 tokens/s | 21.4 tokens/s | 1.1 J |
| LFM2.5 8B-A1B | llama-ai | A100 | 83 tokens/s | 17.4 tokens/s | 1.5 J |
| LFM2.5 8B-A1B | llama-ai | X100 | 66 tokens/s | 13.2 tokens/s | 1.7 J |

- The scratch memory helps LFM2.5 most: it reads 43 % faster. Qwen3 4B reads 21 % faster and Qwen3.5 2B 8 %. All
  three write 11 to 23 % faster.
- Compared with the days before, the largest change was 15 %.
- No other setting was faster for Qwen3 4B: not fewer threads, not an 8-bit cache, not flash attention switched off.

### The agent with the scratch memory

Qwen3 4B answered the 26 questions to ObservANT again, with and without the scratch memory on one day:

| Model | Cores | Right answers | Time per question | Energy per question |
| --- | --- | --- | --- | --- |
| Qwen3 4B | A100+TCM | 23 of 26 | 23 s | 571 J |
| Qwen3 4B | A100 | 24 of 26 | 30 s | 717 J |

- An answer takes 25 % less time and 20 % less energy with it. The board draws 25 W instead of 24 W.
- The right answers differ by one, and that is noise.

### The agent that looks everything up

The agent above got a summary of the last seven days with every question. The models took it for the whole log, and
did not look up the other days. The newer agent gives them only the camera's name and the date, so they must call a tool:

| Model | Cores | Right answers | Time per question | Energy per question |
| --- | --- | --- | --- | --- |
| Qwen3 4B | A100+TCM | 26 of 26 | 16 s | 392 J |
| Qwen3.5 2B | A100+TCM | 21 of 26 | 9 s | 210 J |
| LFM2.5 8B-A1B | A100+TCM | 13 of 26 | 12 s | 318 J |
| Qwen3 4B | A100 | 26 of 26 | 21 s | 539 J |
| Qwen3.5 2B | A100 | 21 of 26 | 9 s | 205 J |
| LFM2.5 8B-A1B | A100 | 13 of 26 | 15 s | 396 J |

- Qwen3 4B gets every answer right and needs a third less time than the agent before it. It reads less text now.
- 26 of 26 is a little lucky. In both questions that compare two days, the day named first is the right one.
- On a PC the same model got 52 of 52 right on two other invented logs. The agent of the first table got 42.
- Qwen3.5 2B gains a few answers. LFM2.5 8B-A1B gains nothing: in between, another version of the agent had 19 with it.
  It keeps calling tools until its turns are over, or writes the call as text. Use Qwen3 4B for this agent.

### Time to the first token

The wait before the first word is the time to read what the model does not know yet. This is llama.cpp's own log for
Qwen3 4B on the A100 cores with the scratch memory:

| Prompt | Tokens to read | Time to read |
| --- | --- | --- |
| First question after the start | 1121 | 14.7 s |
| The same question, one minute later | 31 | 2.4 s |
| "Rename this camera to Garden." right after it | 11 | 0.9 s |

This run used an agent that sends the current minute with the question and not in front of the tools. An agent with the
minute in front reads about 1000 tokens again whenever it changes, and that takes 14 s. The newest one sends no clock.

The slides hold a recording of three prompts to the same agent, right after a first run of them. It wrote 8.6 tokens/s:

| Prompt | First token | Whole answer |
| --- | --- | --- |
| Visits on two days together, `day_summary` for each | 3.1 s | 34 s |
| The name of the cat's owner, which no tool knows | 2.5 s | 6 s |
| Turn the picture by 180 degrees, until it asks for a yes | 1.3 s | 4 s |

## Repeat it

All scripts are in `scripts/linux/observant/bench/`. Copy this folder to the board, and build llama.cpp for it on an
amd64 PC:

```bash
scp -r scripts/linux/observant/bench BOARD:
scripts/linux/observant/bench/k3-llama.sh BOARD bench/llama
scripts/linux/observant/bench/k3-plugin.sh BOARD bench/plugin
ssh BOARD bench/k3-models.sh bench/models
```

`k3-llama.sh` builds in the family image on the PC, because the same clang needed over four minutes for one file on the
board. `k3-models.sh` fetches the three models by revision and checksum, 8.4 GB in all. `k3-plugin.sh` brings the scratch
memory's library along ([camera-performance.md](camera-performance.md#spacemits-plugin)). `k3-llama.sh` makes two builds: `llama-ai` with SpacemiT's AI instructions and `llama-rvv` with plain vector code.

The speed test runs in that folder on the board. It
[waits for a quiet board](camera-performance.md#repeat-the-benchmark). Leave out the first line to test without the scratch
memory:

```bash
export LD_LIBRARY_PATH=$PWD/plugin/tcm
./k3_llm.py model.gguf --build llama-ai A100 llama/llama-ai/llama-bench \
  --build llama-ai X100 llama/llama-ai/llama-bench --csv speed.csv
```

The agent tests need a model server. Start it on the board. llama.cpp rearranges a model for the A100 cores first, which
takes one to four minutes:

```bash
./k3-llama-server.sh A100 llama/llama-ai/llama-server model.gguf
```

For the X100 cores, start it with `nice -n 10 ./k3-llama-server.sh X100`, as in the table above. The live camera needs
the same cores, and `nice` lets it go first.

Then ask the questions. The agent is newer than release 2.3.0, so build it on the PC first. `k3-observant.sh` puts it
beside the installed ObservANT, whose libraries it uses, and changes nothing there:

```bash
scripts/linux/observant/bench/k3-observant.sh BOARD bench/observant
```

In a second shell on the board, `OBSERVANT` names that build:

```bash
OBSERVANT=observant/observant ./agent.sh http://127.0.0.1:8391 --model "Qwen3 4B" --cores A100 --csv agent.csv
```

`agent.sh` starts a second ObservANT with the invented log, without a camera, and stops it at the end. The questions
change settings, so `agent_bench.py` refuses an ObservANT without this log. The camera in use stays as it is.

One command asks all three models, on each kind of cores that you name. `+TCM` adds the scratch memory:

```bash
OBSERVANT=observant/observant ./k3-agent.sh models agent.csv A100+TCM A100 X100
```

`BENCH_LOG=1` invents another log, and so does every other number. Compare two versions of the agent on several logs: with
one log alone, a few answers more or fewer are chance.

The tool calls come from a checkout of OrchestrANT, for example on a PC with an SSH tunnel to port 8391:

```bash
python benchmarks/bench_tools.py --base-url http://127.0.0.1:8391 --model "Qwen3 4B" --output tools.json
./bench_table.py tools.json --cores A100 --csv tools.csv
```

Every script adds its rows to the file behind `--csv`, so several models share one file. `--plug ADDRESS` adds the energy
from a [smart plug](camera-performance.md#what-the-k3-draws). Without one, the tables say "not measured".

### A thinking model needs an option

ObservANT cuts an answer off after a number of tokens, and thoughts count too. So the models here answer without thinking.
`k3-llama-server.sh` passes further options on to llama.cpp: `--reasoning off` for Qwen3.5, `--reasoning-budget 0` for
LFM2.5.

### Another board or another model

Only the scripts that start with `k3` need a K3. `agent.sh` asks any ObservANT through any server that speaks OpenAI's
API. `coco_accuracy.py` scores any detector with this input and output. `plug_power.py` measures any command.

`test-k3-bench.py` runs the benchmarks against fake llama.cpp programs, a fake plug and a fake ObservANT. It does not
cover `coco_accuracy.py`, `k3-ai-cores.sh`, `k3-llama.sh`, `k3-observant.sh` and `k3-plugin.sh`.
