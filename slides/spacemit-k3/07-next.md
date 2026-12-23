# What comes next

## Half of the chip is still waiting

::: {.cards columns=3}
- [**Ship the plugin**]{.dark} It runs with the ONNX Runtime from my image. Now the image has to bring it along.
- [**Use it in my camera**]{.accent} ObservANT needs a setting for the A100 cores. Today it runs on the X100 cores.
- **A faster agent** The next version, as in the video, reads its instructions only once. It still needs the full test on the AI cores.
- **Release the agent** So far only a test copy on my board can chat. The camera at home cannot do it yet.
- **Fix 4-bit models** ONNX Runtime 1.31 crashes on them in its vector code, at least in the QEMU emulator.
- **Build in CI** GitHub has no riscv64 runner, so I still make the K3's package by hand.
:::

::: source
Sources: SpacemiT Bianbu documentation, ONNX Runtime; OxidANT and OmniAccelerANT, BACKLOG.md
:::

::: notes
The first card is the next step for ObservANT. SpacemiT's plugin runs on my board, also with the ONNX Runtime from my own image. Before my camera uses it, the A100 cores need a long run: another owner of this board type reports stalls after minutes of full load. My longest run took 16 minutes, with short breaks, and showed none.
:::

## Future work: where more speed may hide

::: {.cards columns=3}
- [**An 8-bit detector**]{.accent} Smaller numbers could be faster than 43\ ms. Does the accuracy survive?
- **16 bits on the X100 cores** ONNX Runtime has a switch for it. It is off in my build.
- **Both halves together** The camera on the X100 cores, the models on the A100 cores, all at once.
- **The video unit** Hardware encoding would take the largest cost of a viewer off the X100 cores.
- **Shorter texts** The longer the text, the slower the model writes. The agent could keep less of it.
- [**A whole day at full load**]{.dark} So far I have tested minutes. My camera runs day and night.
:::

::: source
Source: OmniAccelerANT and ANTfrastructure, BACKLOG.md. These are ideas, not results.
:::

::: notes
My numbers are the best I have measured so far, but not the maximum of this chip. These are the things that I find interesting to investigate. I have measured none of them, so I promise no numbers. The long run comes first, because another owner of this board type reports stalls under full load.
:::

## The kit cost \$409 at launch

::: row
::: {.table widths="4,2,2" width=5}
| 16\ GB version, May 2026 | Dollars | Euros |
| --- | --- | --- |
| Kit, pre-order price | 409 | 348 |
| Worldwide shipping | 20 | 17 |
| German import VAT, 19 % | 82 | 69 |
| Total | 511 | 434 |
:::

::: {.cards columns=1 width=3}
- [**About €434 in Germany**]{.accent} The parcel service may add a small customs fee.
- **A pre-order price** The same list shows \$479 crossed out.
:::
:::

::: source
Sources: Sipeed's price list of 11 May 2026, shown by CNX Software; ECB exchange rate of that day, \$1.1765 for €1
:::

::: notes
This is the launch price of the version that I have, not a price from my invoice. Shipping, tax and euros are my own calculation. Other sellers have the same board at other prices, and I found no official price in euros. Computers are normally duty-free in the EU.
:::

## Sources

- [X100 core](https://www.spacemit.com/products/ai-compute-core/x100) and [K3 chip](https://www.spacemit.com/products/keystone/k3), SpacemiT
- [K3 datasheet V1.12](https://github.com/spacemit-com/docs-chip/blob/main/en/key_stone/k3/k3_docs/k3_ds.md), SpacemiT
- [K3 benchmarks](https://www.cnx-software.com/2026/01/23/spacemit-k3-16-core-risc-v-soc-system-information-and-early-benchmarks/), [launch prices](https://www.cnx-software.com/2026/05/11/rva23-pico-itx-sbc-spacemit-k3-octa-core-risc-v-ai-soc-up-to-32gb-ram-256gb-ufs/) and [review](https://www.cnx-software.com/2026/06/21/spacemit-k3-pico-itx-risc-v-chassis-kit-review-part-2-what-works-what-doesnt-in-bianbu-os-4-0/), CNX Software
- [Exchange rate of 11 May 2026](https://www.bancaditalia.it/compiti/operazioni-cambi/cambio/cambi_rif_20260511), Banca d'Italia
- [ONNX Runtime](https://bianbu.spacemit.com/en/ai/onnxruntime) and [llama.cpp](https://github.com/ggml-org/llama.cpp/blob/master/docs/build-riscv64-spacemit.md) on SpacemiT's chips
- [Plugin for ONNX Runtime](https://github.com/spacemit-com/spacemit-ep) and [its results](https://github.com/spacemit-com/spacemit-ep-benchmark), SpacemiT
- [COCO](https://cocodataset.org), the photo set
- [OmniAccelerANT](https://github.com/Kataglyphis/OmniAccelerANT), [OxidANT](https://github.com/Kataglyphis/OxidANT) and [OrchestrANT](https://github.com/Kataglyphis/OrchestrANT)
- [ANTfrastructure](https://github.com/Kataglyphis/ANTfrastructure) and [DocumANTation](https://github.com/Kataglyphis/DocumANTation)
