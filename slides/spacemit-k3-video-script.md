# Video script: AI on RISC-V

The spoken text for the [slide deck](spacemit-k3/) about the SpacemiT K3, slide by slide. Each heading is the title of a
slide. The eight chapter slides have no heading here: show each one for about three seconds and read its sentence aloud.
When a slide changes, change its text here too. Say it in your own words.

## The text

### Title

*The intro film plays first, 16.5 seconds. It ends on the title slide. Then start to speak.*

It started as a cat camera. Now this little RISC-V board does two AI jobs in my home. It finds objects in pictures, and
it runs a language model that uses tools. No ARM, no x86, no cloud. The chip has eight cores made for AI, and in this
video I test them with both jobs.

### Contents

First you see what already works: my two applications, as short films. Then the results, because I know you want the numbers. After them the future of these AI
cores, the chip, the software, my first project with it, and both benchmarks in detail. At the end you see what comes
next.

### My cat camera at work

*Play the video, 36 seconds. It starts with the whole page of the app.*

Before I talk about chips, look at what I built. This is the page of my cat camera at the feeding through. This is my home, so everything except the cat is blurred. When the model
finds a cat twice in a row, and something moves, that counts as one visit. What you see is a replay. The camera keeps a
diary: when the cat came, and how long it stayed. And it keeps the last five arrivals as videos. The visit is real, but
the times are invented. This camera runs on a Raspberry Pi, with the same software as my K3.

### The K3 counts, stays honest and asks me first

*Play the video, 96 seconds. First the board, then the whole page of the app. The chat starts after 9 seconds and takes 77 seconds.*

A language model runs on this small board, and my camera counts cat visits. From here on you see real time, without a
cut. I ask for the visits on two days together. The model only gets the last few days, and these two are not among them.
But it has tools, and it picks one: day_summary. It gives a date and gets the figures of that day. Seven and eight, so
fifteen. The model decides what to look up, and my program knows the numbers. So the model doesn't have to guess. The
visits are invented, but the answer is right.

Now a trick question: what is the name of the cat's owner? It can't know that, and it says so.

And now: turn the picture by 180 degrees. It asks me first. I press Approve, and look at the cats!

The model had already read its instructions here. On a fresh start, the first word takes about 15 seconds. And this is
the next version of my agent, which is not released yet.

### The numbers behind the video

What did you just see? The model is Qwen3 with 4 billion parameters. It is 2.4 gigabytes small, and it runs in llama.cpp on the eight AI cores of the board. I will explain them later. It wrote 8.6 tokens per second, and the first word came after one to four seconds. In my big test
with 26 questions my newest agent got all 26 right, and the whole board drew about 26 watts.

### RISC-V can already do a lot

PyTorch, ONNX Runtime, llama.cpp, OpenCV, FFmpeg, GStreamer, Python, Rust: all of that runs on this board. I have used
it for months, and it already works quite well. I want to show that AI works on RISC-V with modern open-source tools. It
is not about the best speed. That can still grow.

### One RISC-V board, two AI jobs

Two jobs. Job one is computer vision: a neural network finds objects in pictures, 80 different kinds, and one picture
takes 43 milliseconds. Job two is a language model that works as an agent. It answers questions, it uses tools, and it
asks me before it changes anything. In my test, all 26 answers were right. And all of it runs on this one board, with
at most 27 watts.

### This is my board

This is it, my real board. The chip is under the black cooler with the fan. Here are the USB ports, and here is the
network. The webcam in my hand is all that the camera project needs on top. And the box already says what it is: a
RISC-V AI CPU.

### All key measurements

This is the slide to pause on. The first numbers are the normal cores, called X100. Next to them are the AI cores,
called A100. And the big numbers on the right are the gain. One detection takes 43 milliseconds instead of 236, with a
little less power, and the answers are just as good. The language model reads almost twice as fast. And a whole answer
from the agent takes 23 seconds instead of 44.

### Three language models on the AI cores

Three open models, one table. The first six rows are without the fast memory, so the numbers are a little lower than
before. The last two rows are with it, from another day. It helps LFM2.5 most: it reads 43 percent faster. Qwen3
with 4 billion parameters is the most reliable one: 26 of 26 questions and 40 of 42 tool cases. Its small brother needs
only 9 seconds for an answer, but gets more of them wrong. More about that later.

### SpacemiT already gets much more out of them

So what is possible? These are not my numbers. SpacemiT, the maker of the chip, measured them with its newest software.
YOLO11n finds objects in 14 milliseconds. That is 73 pictures per second, more than twice what live video needs. And
speech to text works too. So let us see how close my own board gets.

### My board comes close to the official numbers

I ran two of the same models. My first try with ResNet-50 was a disappointment: 33 milliseconds, and SpacemiT says 10.
Then I found the reason. These AI cores have their own fast memory, and one small library was missing. With it I get
11.6 milliseconds. The language model reads even a bit faster than the official number, and it writes at 84 percent of
it.

### The AI cores become a plugin

And this is why I am excited. Until now, SpacemiT's software needed its own version of ONNX Runtime. The new version is
a plugin for the normal one. My software already loads plugins for Nvidia, AMD, Intel and Qualcomm. So this chip becomes
just one more plugin. The source code is public, but there is no finished package. So I built it myself, and it runs.

### The new plugin makes my detector 2.3 times as fast

And look at this. This is my own detector. 236 milliseconds on the normal cores. 101 on the AI cores with the old
software. 59 with the new plugin. And with the fast memory: 43. One block is one picture. So while the normal cores
finish one picture, the AI cores finish five. That is 23 pictures per second, at 23 watts for the whole board, and it
finds the objects just as well.

### What this board could do next

Some ideas. Find objects in every picture of a live video. Talk to the board, and it talks back. Or let it describe what
it sees. But first comes a boring test: a whole day under full load. Another owner of this board reports that it stalls.
Tell me in the comments which idea I should build first.

### The K3 is the SoC, the X100 its CPU core

This is the SpacemiT K3. It has sixteen cores of two kinds. The eight white blocks are the X100 cores, and they run
ordinary software. The eight green blocks are the A100 cores, and they are made for AI. And yes, that A100 has nothing
to do with Nvidia.

### The X100 cores run ordinary software

These are the cores for everything that is not an AI model: Linux, the web page, the video. The X100 starts up to four instructions per cycle, out of order, and it has 256-bit vector registers. The important word
is RVA23. That is a list of features a RISC-V chip must have, and vectors are on it. So Linux software can finally rely
on them.

### The X100 and the A100 split the work

One bar is one core. The AI cores work on vectors that are four times as long. Now look at the last line of the table:
the camera I use every day runs on the X100 cores only. The AI cores did the work in my benchmarks and in the film with the language model. They come to the camera when the plugin is part of my image.

### The fast memory is small, but very close

My language model needs 2.4 gigabytes: that is this whole slide. The small gold field is the fast memory. All eight AI
cores together have only 3 megabytes of it. Think of a kitchen: the normal memory is the pantry, and the fast memory is
the worktop. It is small, but everything on it is at hand. So the software brings the model piece by piece. My detector
needs 43 milliseconds with it and 59 without.

### Three headline numbers need a footnote

Be careful with the marketing numbers. SpacemiT's pages say 2.5 and 2.4 gigahertz, and the newest datasheet says 2.2.
The 60 TOPS count only for small INT4 numbers on the AI cores. And they say that it is like a Cortex-A76, the core in a
Raspberry Pi 5. But in this 7-Zip test on one thread, the K3 is 13 percent slower than the Pi. With all cores it is
almost twice as fast, because it has eight of them and the Pi has four.

### One image tag runs on every board

Now the software. I build one container image for three architectures: amd64, arm64 and riscv64. The K3 pulls the same
tag as my Raspberry Pi and gets its own version. No special SDK.

### Vector code needs more than a compiler flag

This is the tricky part. The compiler setting covers C and C++, but OpenCV, ONNX Runtime and Rust each have their own
switch. If you forget one, nothing breaks. It is just slow. So a test looks into the finished libraries and fails if
there is no vector code.

### One board takes the picture and serves it

This is where it all started: ObservANT, my cat camera. A USB webcam, GStreamer, ONNX Runtime with a small detection
model, and WebRTC to the browser. All of it is one Rust service on one board.

*No live view here: it would show my home. You saw the film at the beginning.*

### One detection takes 0.6 seconds

One detection takes 0.6 seconds. The Raspberry Pi 5 needs 0.3, the Pi 4 needs 0.9. The model gets two threads on every
board, so the settings are equal. For a cat that is fast enough.

### Waiting is cheap, a viewer is not

One dot is one percent of a core. As long as nothing moves, the camera needs one dot. With the lights on it was 16
percent, because the model then looks for cats twelve times a minute. A viewer costs half a core, because the video is
encoded again for each viewer. Don't read this slide as chip against chip: the K3 has a USB webcam, and my Pi 5 boards
have Raspberry Pi cameras.

### The board itself needed little setup

The board is a K3 CoM260 with 16 gigabytes of memory, running Ubuntu 26.04. The setup was short: rights for the webcam,
ports in the firewall, and a package that the board builds itself in about eight minutes.

### The K3 has to find objects in pictures

Now the first of two benchmarks: computer vision. The network knows 80 kinds of objects. On this picture it has to find
Summy and Thundy, my cats. I measure three things. How fast is it? Is it right, on 500 photos that are not mine? And how
much power does it need?

### The load moves to the other half of the chip

This is a real picture from the board. At the top, the model runs on the normal cores, zero to seven. At the bottom it
runs on the AI cores, eight to fifteen. Same chip, other half.

### With the old software: 2.4 times as fast

This is my first benchmark, with SpacemiT's older software. The normal cores need 236 milliseconds for one picture. The
AI cores need 100. But only with SpacemiT's own software and with 16-bit numbers. My own build runs there too, but it is
slow.

### Five times the speed for less power

My K3 hangs on a smart plug. The white part of each bar is the board at rest: about 13 watts. With all normal cores busy
it is 25, with the AI cores and the new plugin 23. So I get 5.5 times the speed for a little less power.

### The answers are just as good

Fast and wrong would be useless. So both halves looked at the same 500 photos. The score is 46.8 percent on the normal
cores and 46.7 on the fastest setting. That is a normal score for a model this small, and the point is: nothing got
lost.

### At their best, the X100 cores match a Pi 5

And the Raspberry Pi 5? With two threads on each board, the Pi is 1.8 times as fast. But the Pi has four cores, and the
K3 has eight. With seven threads the K3 needs 281 milliseconds, the Pi 332. So without the AI cores, the two are about
level. One thing is still open: my Pi software has a speed option that I haven't tried yet.

### A smart plug measures the whole board

This is the plug's own page. The green frame shows the power: 22 watts, while the AI cores are at work. But look at the
first line, the voltage: 295 volts. My socket does not have 295 volts, so the plug is not calibrated, and I don't trust
its watts to the last digit. But the comparison holds, because the error is the same every time.

### A language model on the K3 uses tools

Now the second benchmark. My camera can talk. I ask: how many visits were there on the 12th of December? A language
model reads that and picks a tool. ObservANT looks into its visit log, and the model turns the result into an answer. If
I want to change something, it waits for my yes. All of it runs on this board. No cloud, no graphics card. The agent is
brand new and in no release yet. So I tested a second copy of my camera software on the same board.

### It looks things up, and it asks before a change

This is the real page. At the top I ask about the 12th of December. The model says which tool it needs, and then it
answers: seven visits. At the bottom I ask for a new name for the camera. Nothing happens until I press Approve. These
visits are invented, by the way. My real log would show you when I'm at home.

*A live question needs a newer ObservANT on the board and a running language model. The camera does not have them yet.*

### Qwen3 4B answers all 26 questions right

I tested three open models. One dot is one question, and a full dot is a right answer. On the left are 26 questions to
my camera, on the right 42 tool-use cases from my own test project. Qwen3 with 4 billion parameters is the best: 26 of
26. And with two other invented logs it got 52 of 52. That was not so at first, and the next pictures show why. I also
like this part: when I asked for the colour of the cat, no model made something up. All three said that the log doesn't
know that.

### My newest agent is better and faster

In this picture, further left is faster, and higher up is better. The arrows go from my first agent to my newest one.
The best model went from 22 right answers to 26, and from 33 seconds to 21. The gold point is the same with the fast
memory: only 16 seconds. What did I change? My first agent told the model what had happened in the last seven days. That
sounds helpful. But the model took it for everything there is, and didn't look any further. Now it gets no summary, so it
has to look things up. One model doesn't like that: LFM2.5 calls one tool after the other until its turns are over. So
the agent and the model have to fit together.

### The AI cores write 1.6 times as fast

Now the question I had myself: do the AI cores help here too? Yes, but less than with the camera pictures. They write
about 1.6 times as fast as the normal cores. Nine or fifteen tokens per second is faster than I can read. But there is a
catch. The longer the text, the slower it gets. After 2600 tokens the best model writes only three and a half.

### Where the models went wrong at first

My favourite slide. When did the last visit on the 10th of December begin? The model says 06:12, and that was the first
one. How many visits yesterday? None, says another model, but there were three. Seven of the 25 wrong answers found no
visits at all. That was not only the model's fault. My first tool listed only the last days and didn't say so. Now it
says what it leaves out, and that is one reason for the 26 of 26.

### Half of the chip is still waiting

The next step is clear: SpacemiT's plugin already runs with the ONNX Runtime from my image. Now the image has to bring
it along, so that my camera can use the AI cores. Two smaller things are left: 4-bit models still crash in ONNX
Runtime's vector code, and GitHub has no RISC-V machines. So I build the package for this board by hand.

### llama.cpp may soon be faster with long texts

Remember that long texts make the model slow? Help is on the way. Two changes for llama.cpp are waiting on GitHub. One
makes writing up to 2.9 times as fast with a very long text. The other fixes wrong answers. These are not my numbers, and
I have not tested it yet.

### Future work: where more speed may hide

Is this the maximum? No. An 8-bit detector could be faster, if it still finds the cats. The normal cores can calculate
with 16 bits, but that switch is off in my build. The video unit is idle. And before my camera uses the AI cores, I want
to see them work for a whole day.

### The kit cost $409 at launch

What does it cost? When the pre-orders opened in May, the version with 16 gigabytes was 409 dollars. I found no official
price in euros, so I did the math. With shipping and German import tax it comes to 511 dollars, and that is about 434
euros.

### Sources

All sources are on this slide. The full article is on my blog, and there you can also download the data of both
benchmarks as CSV files. The code is open source on GitHub. If you have a RISC-V board, tell me in the comments what you
run on it.

## Title ideas

- AI on RISC-V: computer vision and an LLM agent on one small board
- I tested the AI cores of a RISC-V chip twice (SpacemiT K3)
- This RISC-V board runs an AI agent without a cloud

## Description

The SpacemiT K3 is a 16-core RISC-V chip, and eight of its cores are made for AI. I test them with two jobs: computer
vision, and a language model as an agent that uses tools. You see all speeds, the power and the accuracy, measured on my
own board. I also show what the chip could reach, and why SpacemiT's new plugin for ONNX Runtime matters. The data is on
my blog.

- Code: https://github.com/Kataglyphis/OmniAccelerANT
- Agent tests: https://github.com/Kataglyphis/OrchestrANT
- Build system: https://github.com/Kataglyphis/ANTfrastructure
- Blog: https://jonasheinle.de
- llama.cpp on the K3: https://github.com/ggml-org/llama.cpp/blob/master/docs/build-riscv64-spacemit.md
- K3 datasheet: https://github.com/spacemit-com/docs-chip/blob/main/en/key_stone/k3/k3_docs/k3_ds.md
- SpacemiT's plugin: https://github.com/spacemit-com/spacemit-ep
- SpacemiT's results: https://github.com/spacemit-com/spacemit-ep-benchmark
- 7-Zip numbers: https://www.cnx-software.com/2026/01/23/spacemit-k3-16-core-risc-v-soc-system-information-and-early-benchmarks/
- Launch prices: https://www.cnx-software.com/2026/05/11/rva23-pico-itx-sbc-spacemit-k3-octa-core-risc-v-ai-soc-up-to-32gb-ram-256gb-ufs/
- 7-Zip with all cores: https://www.cnx-software.com/2026/06/21/spacemit-k3-pico-itx-risc-v-chassis-kit-review-part-2-what-works-what-doesnt-in-bianbu-os-4-0/
