# GenieX v0.6.1 measurements

These measurements were taken on GenieX v0.6.1 (llama.cpp `0eadefe`) on 2026-09-05, on the
Snapdragon host. They moved here from the ANTfrastructure page
[GenieX on Snapdragon](https://github.com/Kataglyphis/ANTfrastructure/blob/develop/docs/geniex-local-ai-setup.md), by the owner's decision. The v0.5.0
measurements were removed from that page. Each row was re-measured on the host after the update, not read from a changelog.

<a id="function-calling"></a>

## The 2B cannot do function calling (v0.6.1)

**Unchanged.** The same prompt still returns markdown fences and no tool-call template.

<a id="coding-benchmark"></a>

## The coding benchmark, re-run on v0.6.1

The six models on the classic set, same lanes and same tasks, run on v0.6.1. Ranked by pass rate over *measured* attempts, cuts and transport errors excluded:

| Model | Lane | v0.6.1 | Wall v0.6.1 |
|---|---|---|---|
| **QAIRT Qwen3-4B-Instruct W4A16** | NPU | **3/3, 0 cut** | **26.7 s** |
| GGUF Qwen3.8-27B `Q4_0` | CPU | **3/3, 0 cut** | **93.0 s** |
| GGUF Qwen3.8-9B-Distill `Q4_K_M` | CPU | 3/3, 0 cut | 358.2 s |
| GGUF Qwen3-4B `Q4_0` | CPU | 1/1, **2 cut** | 452.6 s |
| QAIRT Qwen3-1.7B W4A16 | NPU | 1/2, 1 cut | 180.9 s |
| GGUF Qwen3.8-2B-Distill `Q4_K_M` | CPU | 1/3, 0 cut | 32.3 s |

**The recommendation holds on v0.6.1:** the QAIRT 4B-Instruct is 3/3 and still the fastest by a factor of three.

Three things in that table are not what they look like.

**The wall-clock of the reasoning models went up, and that is the cap being gone.** The 9B and the 4B `Q4_0` spend their `<think>` budget; given room they think longer. The models that do not think, both QAIRT bundles and the 27B, got faster.

**The cuts moved from the server to the request.** They are now `max_tokens` (3000 by default) rather than a ceiling nobody could raise. That makes the budget a parameter of the experiment: see below.

**The 2B's 1/3 is within sampling noise.** It samples, because `temperature: 0` is still ignored. A single run of a sampling model is one draw, which is exactly what `--repeats` exists to say.

And one thing that is exactly what it looks like: `GGUF Qwen3-4B Q4_0` scores **1/1 = 100 %** and ranks *below* three models at 3/3. That is the coverage guard in the ranking key working as intended: one surviving attempt does not outrank three clean ones.


<a id="budget-8000"></a>

## The budget at 8000 tokens (v0.6.1)

Re-running the two models that were cut, at 8000 instead of 3000:

| Model | at 8000 |
|---|---|
| GGUF `Qwen3-4B:Q4_0` (CPU) | `merge_sorted` **PASS** (1213 tok, 91 % think), `balanced` **PASS** (1527 tok, 94 %) |
| QAIRT `Qwen3-1.7B:W4A16` (NPU) | 1/2, **still 1 cut** |

**More budget rescues a GGUF model and cannot rescue a QAIRT one.** The 1.7B was cut at **3961 output tokens under an 8000-token budget**, and its prompt was 136 tokens. 136 + 3961 = 4097: the compiled 4096 context, shared between input and output. For a QAIRT bundle `--max-tokens` above `4096 - prompt` is a number with no effect.

**The other edge cost an hour.** `Qwen3-4B:Q4_0` on `parse_version` was cut under the 3000-token budget; given 8000 it generated for **over an hour without finishing**, and the sweep sat behind it. The harness's timeout applied per socket read, so a stream that keeps delivering never tripped it; `bench_coding.py` now bounds the whole attempt with `--deadline` ([OrchestrANT](https://github.com/Kataglyphis/OrchestrANT/blob/develop/benchmarks/README.md#which-model-writes-code-that-actually-runs-bench_codingpy)).

That result is left as "did not finish within the hour". It is a fact about the model, and a more useful one than a number obtained after two.

<a id="task-set-27"></a>

## The 27-task set, re-run on v0.6.1

**16/26 in 624 s** on v0.6.1. Compare it with the earlier published figure only with care, for three reasons that all point the same way:

1. **The tasks are stricter now.** `validation_parse_seat_code` and `validation_parse_range_spec` gained non-ASCII-digit assertions, `validation_parse_kv_pairs` gained whitespace-only cases, `parsing_item_list` had its own reference corrected, and three prompts saying "standard library only" are now enforced. `seat_code` fails on an assertion that did not exist when the earlier run was measured.
2. **CUT is no longer counted as a miss.** The two truncations of the earlier run would be counted differently under today's accounting.
3. **The partial-credit denominators changed**, because setup lines and helper definitions are no longer counted as assertions.

What *is* comparable is the shape: **nine of the eleven failures are near misses**, 19/20, 22/23, 13/15, 12/14, 11/12 and 11/12, the same "mostly right, loses edge cases" picture as before. `rank_quants` (2/6) remains the one task the model does not understand rather than nearly solves.

<a id="agent-benchmark"></a>

## The end-to-end agent benchmark, re-run on v0.6.1

Same harness, same three tasks, same model and lane, scored the same way: by running each scratch repository's own tests afterwards. The only difference from the v0.5.0 run is that the shim is gone. The v0.5.0 measurements were removed from the GenieX page.

| Task | v0.6.1, no shim | Tool calls |
|---|---:|---:|
| `fix_failing_test` | 212.4 s | 7 |
| `add_function_and_test` | 225.8 s | 7 |
| `multi_file_rename` | 219.2 s | 11 |
| **Total** | **657.3 s** | — |

3/3 tasks pass. The gain is the prefix cache: the work per turn did not change, it stopped being paid again on every turn. The run took about 3.5 minutes per task.

This run kept no `git diff` of its workspaces, so its passes cannot be re-audited.

Reproduce with OrchestrANT's `bench_agent.py` and the model `geniex-cpu/empero-ai/Qwen3.8-9B-Distill-GGUF:Q4_K_M` (`geniex-cpu` is the opencode provider key declared in Step 3 of the GenieX page), `--self-test` first ([the commands](https://github.com/Kataglyphis/OrchestrANT/blob/develop/benchmarks/README.md#does-the-whole-agent-loop-work-bench_agentpy)).

<a id="grader-change"></a>

## The grader changed (read first)

The grader changed after a panel review found four defects in it. Read the note in the Measurements section of the GenieX page before you compare any figure here: a re-run must be re-derived, not compared.
