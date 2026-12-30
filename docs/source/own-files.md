# Your own files

*Files* is a mode of [the Assistant](ai-playground.md) on Linux and Windows. You name a folder. The app reads the documents in
it and answers questions from them. Everything stays on this computer. Android and the browser do not show the mode.

## Using it

1. Open **Assistant** → **Files** and choose a folder, or type its path. A folder in your network works too.
2. The app counts first and opens no file. It then shows what it can read, what it cannot, and how much room it needs. Leave
   folders out here if you like.
3. **Read now** starts the reading. You can pause or end it and use the app meanwhile. After a restart it goes on by itself.
4. Choose a model on this computer, the same one that Chat and Agent use. A model on another computer is refused.
5. Ask, on Linux by [speaking](ai-playground.md#the-microphone) if you like. First come the files that fit, then the answer. A number in the answer leads to its file, which opens on a click.

- Questions work as soon as the first file is read.
- Your next question goes along with the last one. **New conversation** starts anew.
- Photos, sound, videos and scanned pages are found by their names only.
- The app looks for new files when it starts and the last count is older than a day, or when you choose **Look for new files**.
  A file that has just changed is read a few minutes later.
- A small model such as Qwen3-0.6B makes mistakes. Look at the file for anything that matters.

**Also find other words with the same meaning** appears above *Your folders* only when
[Ollama](https://ollama.com) runs on this computer with a model for it, such as `bge-m3`.

## What the app keeps

| What | Where |
| --- | --- |
| Your folders and the text it read, about twice the size of the plain text | `knowledge/` in the app's support folder; on Windows in its folder under `%LOCALAPPDATA%` |
| Whether you ended the reading, and the model for *the same meaning* | `own_files.json` in the app's support folder |

No log, saved setting or error report holds a text or the name of a file. **Remove** on a folder forgets what was read there.
The files themselves are only ever read.

## How it is built

The search is OxidANT's ([knowledge.md](https://github.com/Kataglyphis/OxidANT/blob/develop/docs/knowledge.md#for-a-host)).

| Part | What it does |
| --- | --- |
| `lib/src/knowledge/knowledge_client.dart` | `KnowledgeClient`, all that the page knows of the search. The Rust bridge stands behind it |
| `knowledge_controller.dart`, `knowledge_chat.dart` | The folders and the running job, as long as the app runs; the questions, as long as the page |
| `lib/Pages/AiPlaygroundPage/files/` | The page. `files_words.dart` has a sentence for each failure |

- When the window closes, the app stops the reading and waits for it, 12 seconds at most.
- Tests: `test/files_*_test.dart` and `test/knowledge_*_test.dart` use a fake client.
  `integration_test/knowledge_test.dart` reads a small folder through the real bridge, with a scripted model server.
