# What comes next {tone=accent line="My best numbers so far, but not the maximum of this chip."}

## Half of the chip is still waiting {tone=deep}

::: row
::: {.chip waiting=a100 width=4}
- **8 × X100** My camera runs here
- **8 × A100** Measured, but not in my camera yet
:::

::: {.points columns=2 width=9}
- [**Ship the plugin**]{.accent} It runs with the ONNX Runtime from my image. Now the image has to bring it along.
- [**Use it in my camera**]{.accent} ObservANT needs a setting for the A100 cores. Today it runs on the X100 cores.
- **A faster agent** The next version, as in the video, reads its instructions only once. It still needs the full test on the AI cores.
- **Release the agent** So far only a test copy on my board can chat. The camera at home cannot do it yet.
- **Fix 4-bit models** ONNX Runtime 1.31 crashes on them in its vector code, at least in the QEMU emulator.
- **Build in CI** GitHub has no riscv64 runner, so I still make the K3's package by hand.
:::
:::

::: source
Sources: SpacemiT Bianbu documentation, ONNX Runtime; OxidANT and OmniAccelerANT, BACKLOG.md
:::

::: notes
The first two points are the next steps for ObservANT. SpacemiT's plugin runs on my board, also with the ONNX Runtime from my own image. Before my camera uses it, the A100 cores need a long run: another owner of this board type reports stalls after minutes of full load. My longest run took 16 minutes, with short breaks, and showed none.
:::

## llama.cpp may soon be faster with long texts {tone=soft}

::: {.chart height=4.6 title="Qwen3.5 9B on the A100 cores: writing, tokens per second (higher is better)"}
| Text so far | With the change | Today |
| --- | --- | --- |
| None | 4.3 | 4.3 |
| 2048 tokens | 4.2 | 2.7 |
| 8192 tokens | 3.8 | 1.3 |
:::

::: {.points columns=3 height=2.4}
- [**Up to 2.9 times as fast**]{.accent} The AI cores get quicker code for the part that looks back at the text.
- **Not my numbers** The developer measured them on a K3. I have not tested it yet.
- **Fewer wrong words** Another change fixes an error that made a small model repeat itself on a K3.
:::

::: source
Sources: ggml-org/llama.cpp, pull requests 32194 and 35658, both still open on 24 December 2026
:::

::: notes
llama.cpp is the open-source program that runs my language models. On the slide about the writing speed you saw that a long text makes a model slow. This change works on exactly that. It helps most with models like Qwen3.5, whose attention code does not use the AI instructions today. My Qwen3.5 2B is built the same way, so I expect a gain there. For Qwen3 4B I expect less: a similar model only read faster in the developer's test. Both changes are proposals. When they are part of llama.cpp, I will update it and run the same tests again.
:::

## Future work: where more speed may hide

::: {.points columns=3 height=3}
- **An 8-bit detector** Smaller numbers could be faster than 43\ ms. Does the accuracy survive?
- **16 bits on the X100 cores** ONNX Runtime has a switch for it. It is off in my build.
- **Both halves together** The camera on the X100 cores, the models on the A100 cores, all at once.
- **The video unit** Hardware encoding would take the largest cost of a viewer off the X100 cores.
- **Shorter texts** The longer the text, the slower the model writes. The agent could keep less of it.
:::

::: {.band tone=night height=0.19}
::: points
- [**A whole day at full load** So far I have tested minutes. My camera runs day and night.]{.lead}
:::
:::

::: source
Source: OmniAccelerANT and ANTfrastructure, BACKLOG.md. These are ideas, not results.
:::

::: notes
My numbers are the best I have measured so far, but not the maximum of this chip. These are the things that I find interesting to investigate. I have measured none of them, so I promise no numbers. The long run comes first, because another owner of this board type reports stalls under full load.
:::

## The kit cost \$409 at launch

::: {.chart .stack title="16 GB version, May 2026" unit="$,€" height=2}
| 16\ GB version, May 2026 | Dollars | Euros |
| --- | --- | --- |
| Kit, pre-order price | 409 | 348 |
| Worldwide shipping | 20 | 17 |
| German import VAT, 19 % | 82 | 69 |
| Total | 511 | 434 |
:::

::: {.points columns=2}
- [**About €434 in Germany**]{.accent} The parcel service may add a small customs fee.
- **A pre-order price** The same list shows \$479 crossed out.
:::

::: source
Sources: Sipeed's price list of 11 May 2026, shown by CNX Software; ECB exchange rate of that day, \$1.1765 for €1
:::

::: notes
This is the launch price of the version that I have, not a price from my invoice. Shipping, tax and euros are my own calculation. Other sellers have the same board at other prices, and I found no official price in euros. Computers are normally duty-free in the EU.
:::

## Sources {tone=night layout=closing}

- [X100 core](https://www.spacemit.com/products/ai-compute-core/x100) and [K3 chip](https://www.spacemit.com/products/keystone/k3), SpacemiT
- [K3 datasheet V1.12](https://github.com/spacemit-com/docs-chip/blob/main/en/key_stone/k3/k3_docs/k3_ds.md), SpacemiT
- [K3 benchmarks](https://www.cnx-software.com/2026/01/23/spacemit-k3-16-core-risc-v-soc-system-information-and-early-benchmarks/), [launch prices](https://www.cnx-software.com/2026/05/11/rva23-pico-itx-sbc-spacemit-k3-octa-core-risc-v-ai-soc-up-to-32gb-ram-256gb-ufs/) and [review](https://www.cnx-software.com/2026/06/21/spacemit-k3-pico-itx-risc-v-chassis-kit-review-part-2-what-works-what-doesnt-in-bianbu-os-4-0/), CNX Software
- [Exchange rate of 11 May 2026](https://www.bancaditalia.it/compiti/operazioni-cambi/cambio/cambi_rif_20260511), Banca d'Italia
- [ONNX Runtime](https://bianbu.spacemit.com/en/ai/onnxruntime) and [llama.cpp](https://github.com/ggml-org/llama.cpp/blob/master/docs/build-riscv64-spacemit.md) on SpacemiT's chips
- [Plugin for ONNX Runtime](https://github.com/spacemit-com/spacemit-ep) and [its results](https://github.com/spacemit-com/spacemit-ep-benchmark), SpacemiT
- [COCO](https://cocodataset.org), the photo set
- [OmniAccelerANT](https://github.com/Kataglyphis/OmniAccelerANT), [OxidANT](https://github.com/Kataglyphis/OxidANT) and [OrchestrANT](https://github.com/Kataglyphis/OrchestrANT)
- [ANTfrastructure](https://github.com/Kataglyphis/ANTfrastructure) and [DocumANTation](https://github.com/Kataglyphis/DocumANTation)
