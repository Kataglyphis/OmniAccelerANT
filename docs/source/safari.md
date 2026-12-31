# The web app in Safari

On a Mac, an iPhone or an iPad the app runs in Safari: open
[the hosted app](https://kataglyphisinferenceengine.jonasheinle.de/app/). There is nothing to install, and pictures and
questions stay on the device.

## What runs

| Part | In Safari |
| --- | --- |
| Finding objects in a photo | On the CPU. From Safari 26 on macOS 26 or iOS 26 on the GPU, which nobody has tried yet |
| The Assistant's own language models | On the CPU, with SmolLM2 or Qwen3 |
| Several CPU cores at once | Yes. The page needs the headers in [The web build](web-build.md#serving-the-web-build) |
| The ESP32 board over a cable | No. Safari has no Web Serial, and the page says so |
| An NPU | No. Safari has no WebNN |

The app asks the browser what it has and picks the build. The table under a picture names the one that ran.

## What was tested

The hosted app ran in WebKit 27.2, the engine inside Safari, on Linux:

- It starts without an error, on an isolated page.
- The photo with two cats shows both, on the CPU with four threads.
- SmolLM2 and Qwen3 load, and both name Paris as the capital of France.

WebKit on Linux has no WebGPU, and it is not a Mac. No CI lane opens Safari either. The camera, the app without a
connection and the GPU therefore need the check below.

## Check it on a Mac

1. Open the hosted app in Safari 26 or later.
2. Go to *Camera*, then *Photo*, and open a picture of a cat. It gets a box, and the table says *Runs on: GPU (WebGPU)*.
3. Start the live picture and allow the camera.
4. Load SmolLM2 in the *Assistant* and ask for the capital of France.

If the table says *CPU (WebAssembly)*, its row *Why this build* gives the reason.

## The other engines

ANTfrastructure's image carries more engines for the browser, among them OpenCV.js, IREE and llama.cpp. What each needs
from Safari, and which Safari version lacks what, is on
[the hub's page](https://github.com/Kataglyphis/ANTfrastructure/blob/develop/docs/web-ai-runtimes.md#safari).
