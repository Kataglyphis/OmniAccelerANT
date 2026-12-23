# Benchmark 1: Computer vision {tone=accent picture=title.jpg focus="0.2,0.5" alt="My SpacemiT K3 board in my hand" line="Finding objects takes 43 ms on the AI cores, instead of 236."}

## The K3 has to find objects in pictures

::: row
::: {.stats columns=2 width=5.2}
- [**80**]{.accent} kinds of objects that the model DEIM-D-FINE-N knows
- **15\ s** of speed test for each setting, on one picture
- **500** photos of COCO, a public photo set, for the accuracy
- **1** smart plug for the power of the whole board
:::

::: {.photo width=4.3 focus="0.5,0"}
![Summy and Thundy, found by the AI cores](cats-panel.jpg)
:::
:::

::: notes
The frames and percentages are the real result from the AI cores. I replaced the background of the photo afterwards. Both kinds of cores get the same model, the same picture and up to eight threads. My camera uses this model too. The photo is from my public ANThology repository.
:::

## The load moves to the other half of the chip {tone=night}

::: {.photo fit=inset}
![](cores-load.png){alt="Load of all 16 cores: first the X100 cores work, then the A100 cores"}

- [the X100 cores at work]{.bare box="0.037,0.1,0.46,0.382"}
- [the A100 cores at work]{.bare box="0.499,0.604,0.478,0.382"}
:::

::: notes
These are real pictures from the board. Linux shows all sixteen cores. A program has to ask for the A100 cores, or it stays on the X100 cores. A few helper threads and my live camera keep some of the normal cores busy.
:::

## With the old software: 2.4 times as fast

::: row
::: {.chart width=5 unit=ms title="One detection, 8 threads, ms (lower is better)" highlight="A100 with 16-bit numbers" quiet="X100"}
| Cores | Time |
| --- | --- |
| X100 | 236 |
| A100 | 203 |
| A100 with 16-bit numbers | 100 |
:::

::: {.hero width=3}
# 100\ ms

**instead of 236 ms** That is ten pictures per second.

- **Only with SpacemiT's software** Our own ONNX Runtime runs there too, but needs 719\ ms.
- **The new plugin is faster** It needs 43\ ms, as chapter 2 shows.
:::
:::

::: source
Source: OmniAccelerANT, camera-performance.md, measured in December 2026
:::

::: notes
The X100 bar is our own ONNX Runtime build, the fastest one I have for those cores. The A100 bars use SpacemiT's build and provider, because only that knows the AI instructions. On the X100 cores 95 percent of the runs stay under 552 milliseconds, because my live camera works there too.
:::

## Five times the speed for less power

::: row
::: {.chart width=5 unit=W title="Power of the whole board, watts (lower is better)" base="13, At rest" highlight="With the new plugin" quiet="X100"}
| Cores | Power |
| --- | --- |
| X100 | 25 |
| A100 | 22 |
| A100 with 16-bit numbers | 19 |
| With the new plugin | 23 |
:::

::: {.cards columns=1 width=3}
- [**23 instead of 25\ W**]{.accent} And the plugin needs 43\ ms for a picture, not 236.
- **13\ W at rest** The whole board, while the camera waits.
- **All at once** The last bar has the plugin, 16-bit numbers and the fast memory.
:::
:::

::: source
Source: OmniAccelerANT, camera-performance.md, measured at the wall in December 2026
:::

::: notes
The plug measures the whole board with its power supply and its fan, while one detection follows the other. Without the 13 watts at rest, the AI cores with the new plugin add 10 watts and the X100 cores 12.
:::

## The answers are just as good {tone=accent}

::: {.hero title="Accuracy on 500 photos, COCO average precision in % (higher is better)"}
# 46.8\ %

**X100 cores** The A100 cores reach it too.

# 46.7\ %

**A100 cores with 16-bit numbers** The new plugin reaches the same value.

- **0.1 points** That is all the smaller numbers cost.
- **Cats alone** 86.2 on the X100 cores and 85.5 on the fast setting.
:::

::: source
Source: OmniAccelerANT, camera-performance.md; COCO validation set, the first 500 pictures
:::

::: notes
Average precision says how many objects the model finds, and how exactly its boxes fit. 46.8 is a normal value for a small model like this one. The important part is that the value does not change on the AI cores.
:::

## At their best, the X100 cores match a Pi 5 {tone=soft}

::: row
::: {.chart width=5 unit=ms title="One detection in the camera service, ms (lower is better)" highlight="K3 with 7 threads"}
| Setting | Time |
| --- | --- |
| K3 with 2 threads | 597 |
| K3 with 7 threads | 281 |
| Pi 5 with 2 threads | 332 |
:::

::: {.points columns=1 width=3}
- [**Eight cores against four**]{.accent} The K3 needs almost all its X100 cores to catch up.
- **Two threads each** With equal settings the Pi\ 5 is 1.8 times as fast.
- **The camera today** It uses two X100 threads. The AI cores come with the plugin.
:::
:::

::: source
Source: OmniAccelerANT, camera-performance.md; K3 measured in December 2026, Pi 5 in October 2026
:::

::: notes
This slide leaves the AI cores out. More threads do not help the Pi 5: the model alone takes 258 milliseconds with two threads and 265 with four. The Pi 5 value is from October and was not measured again. The Arm build of ONNX Runtime leaves an option for faster convolutions off, so the Pi 5 may still get faster.
:::

## A smart plug measures the whole board {tone=night}

::: row
::: {.hero width=3}
# 22\ W

Here the AI cores are at work.

- The K3 hangs on it, with power supply, fan and webcam.
- Not calibrated: a socket has about 230\ V, not 295\ V. So compare the values, but don't take them as exact.
:::

::: {.photo fit=inset width=4}
![The plug's page, name replaced](smart-plug.png)

- [Active Power, 22 W]{.bare box="0.04,0.405,0.9,0.075"}
:::
:::

::: notes
The plug runs Tasmota and shows its values on a small web page.
:::
