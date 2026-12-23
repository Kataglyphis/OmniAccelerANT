# The first project: a camera

## One board takes the picture and serves it

::: flow
1. **Webcam** Logitech C270 on USB
2. **GStreamer** reads the camera through V4L2
3. [**ONNX Runtime**]{.accent} looks for cats on the X100 cores
4. **WebRTC** encodes once per viewer
5. **Browser** shows the stream and the visits
:::

::: {.cards columns=3}
- **One service** A Rust process serves the page, the stream and the API on port 8080.
- **One model** DEIM-D-FINE-N reads a picture of 640\ ×\ 640 pixels.
- **One log** Visits stay listed for 30 days. The last five arrivals keep a picture and a 10\ s video.
:::

::: source
Sources: OmniAccelerANT, observant.md and camera-streaming.md
:::

::: notes
ObservANT is the installable camera inside OmniAccelerANT. On the K3 it found the webcam by itself, and a headless Chrome played the stream.
:::

## My cat camera at work

![A replay: only the cat stays sharp, to protect my home](demo-cat.png)

::: notes
The video shows the page of my camera at the feeding trough. It is a replay of a real visit. This camera runs on a Raspberry Pi, with the same software as the K3. A filter blurs everything except the cat, because this is my home.
:::

## One detection takes 0.6 seconds

::: row
::: {.chart width=5 unit=s title="One detection, seconds (lower is better)" highlight="SpacemiT K3"}
| Board | Time |
| --- | --- |
| Raspberry Pi 5 | 0.3 |
| SpacemiT K3 | 0.6 |
| Raspberry Pi 4 | 0.9 |
| Raspberry Pi 3 B | 2 |
:::

::: {.cards columns=1 width=3}
- [**Equal settings**]{.accent} The model gets two threads on every board.
- **CPU only** All boards use their general-purpose cores.
:::
:::

::: source
Source: OmniAccelerANT, observant.md, as each board's /healthz reports it
:::

::: notes
For my camera 0.6 seconds is enough: a cat stays longer than that. The number matters because it is a CPU result on a chip that also has AI cores.
:::

## Waiting is cheap, a viewer is not

::: {.table widths="4,3,3" height=3}
| Load of the service | SpacemiT K3 | Raspberry Pi 5 |
| --- | --- | --- |
| Idle, share of a core | 1 % | 3 to 4.5 % |
| One viewer, share of a core | 49 % | 18 to 19 % |
| Memory when idle | 245 MB | 180 to 190 MB |
| A snapshot over the network | 38 ms | up to 19 ms |
:::

::: {.cards columns=2 height=2}
- [**Two setups, not two chips**]{.accent} The K3 has a USB webcam, the Pi\ 5 boards have Raspberry Pi cameras.
- **Every viewer costs an encoder** That is about half a K3 core. The chip's video unit could take this work.
:::

::: source
Sources: OmniAccelerANT, camera-performance.md, baseline of 14 October 2026; K3 datasheet V1.12
:::

::: notes
The K3 has eight X100 cores, so one viewer takes about six percent of them. That is still more than watching for cats, which took 16 percent of one core in a lit room.
:::

## The board itself needed little setup

A K3 CoM260 with 16\ GB of memory, running Ubuntu 26.04.

::: {.cards columns=2}
- **Camera rights** An access rule on the video device, and a udev rule that restores it when the webcam is plugged in again.
- **Firewall** Ubuntu's UFW opens the web port and the UDP range that WebRTC uses.
- **No camera stack** A USB webcam needs only V4L2, unlike the Raspberry Pi cameras.
- [**Package**]{.accent} The `.deb` is built on the board itself, in about 8\ minutes.
:::

::: source
Sources: OmniAccelerANT, camera-webrtc.md, observant-packaging.md and BACKLOG.md
:::

::: notes
The commands are in camera-webrtc.md, in the part about the RISC-V SoC.
:::
