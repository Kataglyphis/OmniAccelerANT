# The future of the AI cores

## SpacemiT already gets much more out of them

::: row
::: {.chart width=5 unit=ms title="SpacemiT's results on a K3, 8 A100 cores, ms (lower is better)"}
| Model | Time |
| --- | --- |
| ResNet-50, names a picture | 10 |
| YOLO11n, finds objects | 14 |
| ViT-B/16, names a picture | 29 |
| SenseVoice, speech to text | 57 |
:::

::: {.cards columns=1 width=3}
- [**73 pictures per second**]{.accent} That is YOLO11n. Live video needs about 30.
- **6 times the X100 cores** ResNet-50 with 16-bit numbers and four threads on both. With 32-bit numbers it is only 1.2 times.
- **Not my numbers** SpacemiT measured them on its own board, with its new plugin.
:::
:::

::: source
Source: SpacemiT, spacemit-ep-benchmark, run of 20 December 2026. The chart shows only models that passed its accuracy test.
:::

::: notes
My detector is a different model, so its time is not on this chart. It comes on the next slides. SenseVoice is the speech model itself, for a short piece of sound, without the work before and after it. Not everything is finished: in the same run, 22 of 144 accuracy tests failed. Many of those are detectors with 8-bit numbers.
:::

## My board comes close to the official numbers

::: row
::: {.table widths="4,2,2,2" width=5}
| Eight A100 cores | SpacemiT | My K3 | I reach |
| --- | --- | --- | --- |
| **ResNet-50**, ms | 10.3 | 11.6 | 89 % |
| **Qwen3 4B reads**, tokens/s | 79.7 | 89.8 | 113 % |
| **Qwen3 4B writes**, tokens/s | 11.3 | 9.5 | 84 % |
:::

::: {.cards columns=1 width=3}
- [**One small library**]{.accent} Without the A100 cores' own fast memory ResNet-50 took 33\ ms.
- **Reads 19\ % faster** Qwen3 4B gains from the fast memory too, and it writes 11\ % faster.
- **Not quite equal** My ResNet-50 is another file, and my test texts are longer.
:::
:::

::: source
Sources: SpacemiT, spacemit-ep-benchmark; llama.cpp, build-riscv64-spacemit.md; OmniAccelerANT, camera-performance.md and k3-llm-scratch-memory.csv
:::

::: notes
Here I can put my numbers next to the official ones, because the models are the same. For ResNet-50, fewer milliseconds are better. The first try was three times slower than SpacemiT's result, and more cores hardly helped. The reason was a small library that gives the software access to the fast memory inside the A100 cores. For the language model, SpacemiT read 128 tokens and I read 512. It uses the fast memory here as well. The other slides show the language model without it, because I tested the agent before I had the library.
:::

## The AI cores become a plugin

::: flow
1. **Before** SpacemiT's software needed its own version of ONNX Runtime
2. [**Now**]{.accent} The new version is a plugin for the normal ONNX Runtime
3. **Next** I build it into my own image, beside the plugins for other chips
4. **Goal** One program, and each board brings its own accelerator
:::

::: {.cards columns=3}
- [**The source is open**]{.accent} SpacemiT published it under the MIT licence, as version 2.1.0-a4. There is no finished package, so I built it myself.
- **It runs with my own build** ONNX Runtime 1.31.1 from my image is as fast as SpacemiT's: 42\ ms, with the same boxes.
- **The same way as the others** My images already load plugins for Nvidia, AMD, Intel and Qualcomm.
:::

::: source
Sources: SpacemiT, spacemit-ep on GitHub, 23 December 2026; ANTfrastructure, onnxruntime-single-source.md
:::

::: notes
This is the part I look forward to most. A plugin means that I don't need a special ONNX Runtime for this chip. My program stays the same. It only asks which accelerators are there. I have built it and it runs on my board, with SpacemiT's package of ONNX Runtime 1.31.1 and also with the one from my own image. Both need 42 milliseconds and find exactly the same boxes. Shipping the plugin in my image is still the plan.
:::

## The new plugin makes my detector 2.3 times as fast

::: row
::: {.chart width=5 unit=ms title="My detector, 8 threads, ms (lower is better)" highlight="Plugin with fast memory"}
| Setting | Time |
| --- | --- |
| X100 cores | 236 |
| A100, old software | 101 |
| A100, new plugin | 59 |
| Plugin with fast memory | 43 |
:::

::: {.cards columns=1 width=3}
- [**23 pictures per second**]{.accent} Live video needs about 30.
- **Same accuracy** 46.7\ % on 500 photos, as with the old software.
- **Similar power** The whole board draws 23\ W, and 20\ W with the old software.
:::
:::

::: source
Source: OmniAccelerANT, k3-vision-plugin.csv and k3-vision-speed.csv, measured in December 2026
:::

::: notes
This is my own detector on my own board, and the result I like most. The old and the new software ran in turns, with the same model and the same picture. The old software gets faster with the fast memory too, but only to 85 milliseconds. The X100 bar is from the first benchmark. This is an early version of the plugin, and my test took minutes, not days.
:::

## What this board could do next

::: {.cards columns=3}
- [**Live detection**]{.accent} Objects in every picture of a video. My detector is close, with 23 pictures per second.
- [**Talk to it**]{.dark} Speech in, the agent in the middle, speech out. SpacemiT has all three kinds of models running.
- **See and explain** A model that looks at a picture and describes it in words.
- **Two jobs at once** Vision on some A100 cores and the language model on the others.
- **A faster agent** llama.cpp has quicker code that uses the A100 cores' own memory.
- **First, a long test** Another owner of this board reports stalls under full load.
:::

::: source
Sources: SpacemiT, spacemit-ep-benchmark; llama.cpp; spacemit-com/linux-6.18, issue 17
:::

::: notes
These are ideas and not results. SpacemiT's test list has speech recognition, speech output and the picture part of vision-language models. The last card is important. A device at home runs day and night, so I want to see the AI cores run for a whole day without a problem first.
:::
