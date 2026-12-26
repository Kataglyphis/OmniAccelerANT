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
| [k3-load-test.csv](data/k3-load-test.csv) | One of 183 runs in 24 hours of full load: speed and highest heat |
| [k3-llm-longer-text.csv](data/k3-llm-longer-text.csv) | The speed after 0, 1024 or 2048 tokens of text, with two versions of llama.cpp |
| [k3-llm-agent-scratch-memory.csv](data/k3-llm-agent-scratch-memory.csv) | The same questions with or without the scratch memory |
| [k3-llm-agent.csv](data/k3-llm-agent.csv) | A question to ObservANT, with the right answer and the model's own |
| [k3-llm-agent-new.csv](data/k3-llm-agent-new.csv) | The same questions to the improved agent |
| [k3-llm-agent-llama-new.csv](data/k3-llm-agent-llama-new.csv) | The improved agent with the newer llama.cpp |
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

These rows are the first version of the agent. The next section has the improved one.

### The improved agent

Since 24 December 2026 the agent gives the model no summary of the last days. The model looks every answer up, and an
empty day names the latest visit before it. Nothing in the instructions changes within a day:

| Model | Cores | Right answers | Time per question | Energy per question |
| --- | --- | --- | --- | --- |
| Qwen3 4B | A100+TCM | 26 of 26 | 16 s | 392 J |
| Qwen3.5 2B | A100+TCM | 21 of 26 | 9 s | 210 J |
| LFM2.5 8B-A1B | A100+TCM | 13 of 26 | 12 s | 318 J |
| Qwen3 4B | A100 | 26 of 26 | 21 s | 539 J |
| Qwen3.5 2B | A100 | 21 of 26 | 9 s | 205 J |
| LFM2.5 8B-A1B | A100 | 13 of 26 | 15 s | 396 J |

- **Use Qwen3 4B.** It answers every question right, and needs a third less time than before on the same cores.
- 26 of 26 is a little lucky. In both questions that compare two days, the day named first is the right one.
- LFM2.5 8B-A1B got worse. It often calls tools until its turns are over, and once it still took a day it had not looked
  up for a day without visits.
- A question may take longer than the median: up to 43 s with Qwen3 4B and the scratch memory, 60 s without it.
- The invented log ends on the day of the test, so its right answers differ from the first table's.

A day later the same agent ran with the [newer llama.cpp](#speed-after-a-longer-text):

| Model | Cores | Right answers | Time per question | Energy per question |
| --- | --- | --- | --- | --- |
| Qwen3 4B | A100+TCM | 26 of 26 | 13 s | not measured |
| Qwen3.5 2B | A100+TCM | 23 of 26 | 7 s | not measured |
| LFM2.5 8B-A1B | A100+TCM | 10 of 26 | 10 s | not measured |

- The answers take 12 to 23 % less time. The longest answer of Qwen3 4B took 33 s instead of 43 s.
- Each question ran once, and the log's days moved on. So two or three right answers more or less say nothing about
  llama.cpp.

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
- The longer the text, the slower a model gets ([below](#speed-after-a-longer-text)).

With SpacemiT's `libspine_tcm.so` in `LD_LIBRARY_PATH`, llama.cpp uses the A100 cores' scratch memory (`+TCM`). The first
test of it, and all three models on another day:

| Model | llama.cpp | Cores | Reads | Writes | Energy per written token |
| --- | --- | --- | --- | --- | --- |
| Qwen3 4B | llama-ai+TCM | A100 | 90 tokens/s | 9.5 tokens/s | 2.8 J |
| Qwen3 4B | llama-ai | A100 | 75 tokens/s | 8.5 tokens/s | 3.0 J |
| Qwen3.5 2B | llama-ai+TCM | A100 | 94 tokens/s | 14.7 tokens/s | 1.7 J |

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
- Compared with the days before, the largest change was 15 %. So compare only runs of one day.
- llama.cpp's [own table](https://github.com/ggml-org/llama.cpp/blob/master/docs/build-riscv64-spacemit.md) has 79.7 and
  11.3 tokens/s for Qwen3 4B, with 128 tokens to read.
- No other setting was faster for Qwen3 4B: not fewer threads, not an 8-bit cache, not flash attention switched off.

### Speed after a longer text

The agent's instructions, the question and the answers of its tools fill 1100 to 2600 tokens. The more text a model
holds, the slower it gets. Two open changes to llama.cpp help: [#32194](https://github.com/ggml-org/llama.cpp/pull/32194)
makes this case faster, and [#35658](https://github.com/ggml-org/llama.cpp/pull/35658) corrects a wrong start value in the
same code. `k3-llama.sh` builds with both since 25 December 2026. `+new` marks this build:

| Model | llama.cpp | Cores | Text before | Reads | Writes |
| --- | --- | --- | --- | --- | --- |
| Qwen3 4B | llama-ai+TCM | A100 | 0 | 91 tokens/s | 10.8 tokens/s |
| Qwen3 4B | llama-ai+TCM | A100 | 1024 | 57 tokens/s | 9.2 tokens/s |
| Qwen3 4B | llama-ai+TCM | A100 | 2048 | 43 tokens/s | 8.0 tokens/s |
| Qwen3 4B | llama-ai+TCM+new | A100 | 0 | 100 tokens/s | 10.8 tokens/s |
| Qwen3 4B | llama-ai+TCM+new | A100 | 1024 | 77 tokens/s | 9.4 tokens/s |
| Qwen3 4B | llama-ai+TCM+new | A100 | 2048 | 61 tokens/s | 8.3 tokens/s |
| Qwen3.5 2B | llama-ai+TCM | A100 | 0 | 95 tokens/s | 16.6 tokens/s |
| Qwen3.5 2B | llama-ai+TCM | A100 | 1024 | 88 tokens/s | 15.3 tokens/s |
| Qwen3.5 2B | llama-ai+TCM | A100 | 2048 | 80 tokens/s | 14.1 tokens/s |
| Qwen3.5 2B | llama-ai+TCM+new | A100 | 0 | 99 tokens/s | 16.5 tokens/s |
| Qwen3.5 2B | llama-ai+TCM+new | A100 | 1024 | 95 tokens/s | 16.2 tokens/s |
| Qwen3.5 2B | llama-ai+TCM+new | A100 | 2048 | 95 tokens/s | 15.9 tokens/s |
| LFM2.5 8B-A1B | llama-ai+TCM | A100 | 0 | 117 tokens/s | 21.3 tokens/s |
| LFM2.5 8B-A1B | llama-ai+TCM | A100 | 1024 | 107 tokens/s | 20.5 tokens/s |
| LFM2.5 8B-A1B | llama-ai+TCM | A100 | 2048 | 99 tokens/s | 20.0 tokens/s |
| LFM2.5 8B-A1B | llama-ai+TCM+new | A100 | 0 | 119 tokens/s | 21.3 tokens/s |
| LFM2.5 8B-A1B | llama-ai+TCM+new | A100 | 1024 | 113 tokens/s | 20.9 tokens/s |
| LFM2.5 8B-A1B | llama-ai+TCM+new | A100 | 2048 | 109 tokens/s | 20.6 tokens/s |

- After 2048 tokens Qwen3 4B reads 44 % faster than before, and Qwen3.5 2B 19 %. Writing gained 3 to 13 %.
- Both versions write the same text. Three models answered a short and a long prompt word for word alike.
- All values come from the A100 cores with their scratch memory, and are the median of two rounds.

The first agent answered the questions with and without the scratch memory too. It saved 25 % of the time:

| Model | Cores | Right answers | Time per question | Energy per question |
| --- | --- | --- | --- | --- |
| Qwen3 4B | A100+TCM | 23 of 26 | 23 s | 571 J |
| Qwen3 4B | A100 | 24 of 26 | 30 s | 717 J |

### The agent that looks everything up

The agents above got a summary of the last seven days with every question. The models took it for the whole log, and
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

This run used an agent that sends the current minute with the question and not in front of the tools. The first version
read about 1000 tokens again whenever the minute changed, and that took 14 s. The improved agent does not. The newest one
sends no clock.

The slides hold a recording of three prompts to the same agent. The first word came after 1.3 to 3.1 s.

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

`--text-before 0,1024,2048` repeats the table with the longer text. A file with this option has a column more, so give it a
CSV file of its own.

The agent tests need a model server. Start it on the board. llama.cpp rearranges a model for the A100 cores first, which
takes one to four minutes:

```bash
./k3-llama-server.sh A100 llama/llama-ai/llama-server model.gguf
```

For the X100 cores, start it with `nice -n 10 ./k3-llama-server.sh X100`, as in the table above. The live camera needs
the same cores, and `nice` lets it go first.

Then ask the questions. No release has a riscv64 package yet, so build ObservANT on the PC first. `k3-observant.sh` puts it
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

### A day of full load

`k3_load_test.py` keeps all eight A100 cores busy for 24 hours with one model after another. Every 30 seconds it writes
down the speed, the heat and the health of the live camera. It stops as soon as the camera is unhealthy for three minutes
or the chip gets hotter than 90 °C. Without a healthy camera it does not start. Let it outlive your SSH session:

```bash
export LD_LIBRARY_PATH=$PWD/plugin/tcm
nohup ./k3_load_test.py llama/llama-ai/llama-bench models/*.gguf --csv load.csv > load.log 2>&1 &
```

**Passed on 2026-12-26.** The board ran 24 hours without a stall. The live camera was healthy in all 2872 checks, and the
chip stayed between 35 and 50 °C. The last quarter was as fast as the first:

| Model | Runs | Reads, first and last quarter | Writes, first and last quarter | Slowest run writes |
| --- | --- | --- | --- | --- |
| Qwen3-4B-Instruct-2507-Q4_0 | 61 | 80 and 80 tokens/s | 10.5 and 10.5 tokens/s | 9.0 tokens/s |
| Qwen3.5-2B-Q4_0 | 61 | 96 and 96 tokens/s | 16.5 and 16.4 tokens/s | 14.0 tokens/s |
| LFM2.5-8B-A1B-Q4_0 | 61 | 114 and 114 tokens/s | 21.1 and 21.2 tokens/s | 18.0 tokens/s |

Some runs wrote up to 15 % slower. The test does not record why. `bench_table.py load.csv` prints this table from
your own test.

### A thinking model needs an option

ObservANT cuts an answer off after a number of tokens, and thoughts count too. So the models here answer without thinking.
`k3-llama-server.sh` passes further options on to llama.cpp: `--reasoning off` for Qwen3.5, `--reasoning-budget 0` for
LFM2.5.

### Another board or another model

Only the scripts that start with `k3` need a K3. `agent.sh` asks any ObservANT through any server that speaks OpenAI's
API. `coco_accuracy.py` scores any detector with this input and output. `plug_power.py` measures any command.

`test-k3-bench.py` runs the benchmarks against fake llama.cpp programs, a fake plug and a fake ObservANT. It does not
cover `coco_accuracy.py`, `k3-ai-cores.sh`, `k3-llama.sh`, `k3-observant.sh` and `k3-plugin.sh`.
