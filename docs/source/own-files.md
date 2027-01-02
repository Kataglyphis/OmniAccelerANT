# Your own files

*Files* is a mode of [the Assistant](ai-playground.md) on Linux and Windows. You name a folder. The app reads the documents in
it and answers questions from them. Everything stays on this computer. Android and the browser do not show the mode.

## Using it

1. Open **Assistant** → **Files** and choose a folder, or type its path. A folder in your network works too.
2. The app counts first and opens no file. It then shows how much room it needs, what it can read and what it cannot. Leave
   folders out here if you like.
3. **Read now** starts the reading. You can pause or end it and use the app meanwhile. After a restart it goes on by itself.
4. Choose a model on this computer, the same one that Chat and Agent use. A model on another computer is refused. Without one the
   app still counts and lists files, and it shows which ones fit.
5. Ask, on Linux by [speaking](ai-playground.md#the-microphone) if you like. First come the files that fit, then the answer. A number in the answer leads to its file, which opens on a click.

- Questions work as soon as the first file is read.
- After a reading one line says how many files the app left out. It opens to the reasons, which *Your folders* keeps too.
- *How many invoices are from 2024?* and *Which invoices do we have?* get a number or a list that the app writes itself, as long as
  names and texts explain every word. Else the model answers.
- The app always searches first. Where the question needs it, up to two steps follow: it searches again in a folder or a year,
  counts, lists, puts the newest or the oldest first, or reads on in a file. A small line under the answer says what it did.
- If a file fits by its name and was not read, the answer or the list below it names the file and the reason.
- Your next question goes along with the last one, so *And in 2023?* and *And before that?* work. An answer that you stopped, or
  that failed, does not count. **New conversation** starts anew.
- When the answer ends, the lines it comes from are marked in its sources. You see them without opening anything; **Show more**
  shows the text around them. A source without a mark has no line that is sure.
- If the app is not certain, it takes the answer back, says so and shows up to three files that fit best. It notices only the
  smaller part of all wrong answers, so compare what matters with the marked line.
- Photos, sound and videos are found by their names only, and so are [scanned pages](#reading-scanned-pages) until a model reads
  them.
- The app looks for new files when it starts and the last count is older than a day, or when you choose **Look for new files**.
  A file that has just changed is read a few minutes later.
- A small model such as Qwen3-0.6B makes mistakes. Qwen3.5-2B makes fewer and is slower. Look at the file for anything that matters,
  also if no line is marked.
- A sum that the model reckoned itself stands in no file, so the app is not certain about it, even if it is right.

### Finding other words with the same meaning

The switch **Also find other words with the same meaning** stands above *Your folders*. It needs a model of its own, which never
appears among those that answer.

1. Turn it on. The page says how big the download is (283 MB), about how long the preparing takes, and whose model it is.
   **Download** begins it. It goes on when you change the page, but not when you close the app.
2. Then the app prepares your files in the background. The card at the top says how far it is and how long it still takes. You can
   pause it; after a restart it goes on by itself.
3. Meanwhile questions find the words you use, and other words in the pieces that are done. Before the first piece is done the
   answer says that it looked for your words.

- The preparing takes long: about an hour for 37,000 pieces of text on a fast computer (Ryzen 9 9950X; the app takes four threads at
  most), several times that on an older one. The app needs up to 1 GB of memory for the model then.
- On a disk with too little room the download does not begin. **Try again** looks once more.
- Turning the switch off stops the download or the preparing at once. A finished download stays until you choose **Delete the model**,
  which is there without a folder too.
- If the model is damaged or does not start, the page offers to try again or to download it once more. The rest of the page works on.
- **With Ollama:** whoever has [Ollama](https://ollama.com) do this from before keeps it as long as the switch stays on. Turned off
  and on again, it takes the app's own model and prepares all files anew, and nothing leads back to Ollama. A build that runs no
  model of its own offers the one of Ollama, such as `bge-m3`.

### Reading scanned pages

A scanned page is a picture without text. If your folders hold such pages, the switch **Also read scanned pages** stands above the
one for the same meaning and says how many they are.

1. Turn it on. The page says how big the download is (73 MB), about how long the reading takes, and whose model it is.
2. The pages come after your other files. The card at the top counts them, and a pause or a restart loses none.
3. Questions find each page as soon as it is read.

- The reading takes about 1.3 seconds a page on a fast processor (Ryzen 9 9950X) and a fifth of that on a graphics card (RX 9070 XT,
  DirectML). The app takes the card by itself once the card has read a known line without a mistake.
- Of 30 test pages the model read 96.5 % of the words right. Faint pages are the worst, and it does not know handwriting. So compare
  numbers and names with the page.
- Turning the switch off keeps what is read. The model stays until you choose **Delete the model**.

## What the app keeps

| What | Where |
| --- | --- |
| Your folders and the text it read, about twice the size of the plain text | `knowledge/` in the app's support folder; on Windows in its folder under `%LOCALAPPDATA%` |
| The model for *the same meaning*, about 350 MB | `models/meaning/` beside `knowledge/` |
| The model for scanned pages, about 80 MB | `models/scans/` beside `knowledge/` |
| Whether you ended the reading, the name of the model for meaning, and whether scanned pages are read | `own_files.json` in the app's support folder |

No log, saved setting or error report holds a text or the name of a file. **Remove** on a folder erases what was read there,
which the page says while it lasts; with the last folder the conversation goes too. The files themselves are only ever read.

## How it is built

The search and its [steps](https://github.com/Kataglyphis/OxidANT/blob/develop/docs/knowledge.md#the-steps-after-a-search) are
OxidANT's ([knowledge.md](https://github.com/Kataglyphis/OxidANT/blob/develop/docs/knowledge.md#for-a-host)).

| Part | What it does |
| --- | --- |
| `lib/src/knowledge/knowledge_client.dart` | `KnowledgeClient`, all that the page knows of the search. The Rust bridge stands behind it |
| `knowledge_controller.dart`, `knowledge_chat.dart` | The folders and the running job; the questions. They live as long as the app |
| `model_switch.dart` | What both switches share: the app's own model behind them is offered, fetched, used and deleted |
| `meaning_model.dart` | The app's own models for the same meaning and for scanned pages: their folders, their sizes, and how the core calls them |
| `lib/Pages/AiPlaygroundPage/files/` | The page. `files_words.dart` has a sentence for each failure and words for each step |

- Each `Sources` event replaces the list of files. A file's tile goes with its passage, so it stays open, and what the reader looks
  at stays in its place.
- The last event of an answer brings the marked lines (`evidence`) or the doubt (`unsure`), both from OxidANT's
  [rules](https://github.com/Kataglyphis/OxidANT/blob/develop/docs/knowledge.md#the-line-behind-an-answer-and-the-doubt).
  `marked_text.dart` draws the marks behind the letters, with a line under them, and a screen reader hears where a mark begins
  and ends. A closed source shows its marked lines in three lines of text, or in up to eight if a mark needs them.
- What comes with that event moves nothing the reader looks at. An opened source whose line stands in another part of the file
  keeps its text, and that part comes below it. Only a doubt moves whoever reads the end of a long answer: those words are gone.
- The text of a doubt replaces the answer, on the page and in the next question.
- A question goes with the answer before it and up to three earlier questions.
- The page passes on a question without a model. The core then answers what it can count or list, and refuses the rest.
- When the window closes, the app stops the reading and waits for it, 12 seconds at most.
- The model for the same meaning comes from OxidANT's `meaning.lock` through `knowledgeMeaningCatalog`, the ones that talk from
  `llm.lock`. Both use `NativeModelStore`. The core loads one at a time, so a second download waits and says so.
- A cancel shows at once. Over a dead connection the core needs up to a minute to end, and what it meets then is no failure.
- When the window closes, a download is cut after a second at most. One that is all here is unpacked first, in the 12 seconds that a
  reading has too. What a cut one left is deleted at a later start, once it is an hour old.
- `ModelSwitch` holds that store, not the page. A wish for the model is kept without its folder, which would hold the name of the
  account. If the model is gone at the next start, the page offers it again.
- If the index opens only without the model, the page works with words and says that the model does not run. The core loads the
  model only when it needs it, so a damaged one of prepared files shows with the first question (`KnowledgeController.searched`).
- A model from a new `meaning.lock` needs its size in `meaningArchiveBytes` or `scanArchiveBytes`; `test/native_model_store_test.dart` compares
  them.
- Tests: `test/files_*_test.dart`, `test/marked_text_test.dart` and `test/knowledge_*_test.dart` use a fake client, and
  `test/support/fake_models.dart` stands for the core's downloads.
  `integration_test/knowledge_test.dart` reads a small folder through the real bridge, with a scripted model server.
