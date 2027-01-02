<!-- Built from privacy.toml. Change that file, then run ANTfrastructure's privacy_facts.py --write. -->

# Privacy policy for OmniAccelerANT & ObservANT

For the installed apps on Windows, Linux and Android. Last changed: 2 January 2027. [Deutsch](PRIVACY.de.md)

**In short:** the apps work on your own devices. They have no account and no advertising, and they send nothing to me.
One Microsoft component in the Windows apps can [report to Microsoft](#connections-to-other-companies). Camera pictures
leave the device only when you open ObservANT's page from another device, or when you connect ObservANT to another
program yourself.

Responsible: Jonas Heinle, [contact@jonasheinle.de](mailto:contact@jonasheinle.de)

## OmniAccelerANT, the app

| Data | What happens with it |
| --- | --- |
| Camera pictures and photos | The app looks for people, animals and things in them, on your device. It does not save or send them. |
| What it found | Kept in memory for an hour at most, so that the assistant can answer questions about it. Gone when you close the app. |
| Chats with a model on your device | They stay on your device and are not saved. |
| Chats with a server | If you enter a server's address, your messages and the conversation before them go to that server. Its operator decides what happens to them. The app does not save your API key. |
| Your own documents (from version 2.7.0, Windows and Linux) | If you choose a folder in *Files*, the app reads the documents in it and keeps their text in an index on your device. Only a model on the same device may answer from them. Your questions and the answers are not saved. **Remove** on a folder erases what was read there. |
| Speech (Linux only) | Turned into text on your device. The recording is a temporary file, deleted once the text is there. |
| Settings | Language, colours, detection and assistant settings, in a file on your device. |
| Errors (from version 2.6.0) | The time, the app's version, your system and the place in the program, in a file on your device. You can read and delete it on the About page. It is never sent. |

On Windows the files are in `%APPDATA%\com.example\omni_accelerant`, and the index of your documents is in
`%LOCALAPPDATA%\com.example\omni_accelerant`.

## ObservANT, the camera service

ObservANT watches a camera for as long as it runs. On Windows it starts when you sign in, unless you switch that off.

| Data | How long it is kept |
| --- | --- |
| The live picture | Not saved |
| A picture and a short video of each visit | The last five visits |
| When each visit began and how long it lasted | 30 days. Older ones are deleted at the next visit or restart. |
| The latest 20 visits with the kind of animal or thing, and its place in the picture | Until newer visits replace them |
| Settings, such as the camera's name | Until you change them |

It reacts to cats unless you choose something else, such as dogs or people. **Pictures and videos show everything in view,
including people.** If others can come into view, tell them, and follow the law where you live.

On Windows the files are in `%LOCALAPPDATA%\omni-observant`, on Linux in `/var/lib/omni-observant` or
`~/.local/state/omni-observant`.

**Who can see the camera.** Anyone on your local network who opens ObservANT's page can see the live picture, the saved
pictures and the visits, and can change settings. There is no password, and the page is not encrypted unless you set up a
certificate. So use it only in a network you trust. The Windows installer opens the firewall for the local network only.

**What you can connect.** All of this is off until you set it up:

- **Messages** (`notify_url`): the time, length and kind of each visit, how sure the detection was and the camera's name go to the address you enter. The picture does
  not go along, only its address on your camera.
- **Questions about visits** (`llm_base_url`): your question and figures about the visits go to the server you enter. Pictures do not.
- **Other cameras** (`peers`): the cameras you list can read each other's status, visits and pictures.

## Connections to other companies

### GitHub

- When: You download a model in the app. You open the app's About page, which looks for a new version (from version 2.4.0; you can switch that off there). ObservANT on Linux looks for updates every night.
- It receives: Your IP address and what was requested
- [Its privacy policy](https://docs.github.com/privacy)

### Hugging Face

- When: You press the microphone and download the speech model (from version 2.7.0, Linux only).
- It receives: Your IP address and what was requested. Not your voice.
- [Its privacy policy](https://huggingface.co/privacy)

### Microsoft

- When: On Windows, the apps use Microsoft's DirectML to run detection on the graphics card. Microsoft built a usage report into it.
- It receives: Technical data about its use, such as the graphics card and errors. The apps give it no names. Microsoft's licence says this can be sent to Microsoft and that you can turn off much of it, but not all. The Windows settings for diagnostic data are under *Settings → Privacy & security → Diagnostics & feedback*. I do not receive it.
- [Its privacy policy](https://aka.ms/privacy)

### Google

- When: A browser plays ObservANT's live picture, in versions 2.3.0 to 2.7.0. The browser asks a Google server (`stun.l.google.com`) for its own public address, which helps to set up the connection.
- It receives: The IP address. No pictures.
- [Its privacy policy](https://policies.google.com/privacy)

Each company handles this data under its own privacy policy.

To switch off the request to Google, write `"stunServers": []` in ObservANT's
`web\assets\assets\settings\webrtc_settings.json`.

## Deleting your data

Uninstalling the apps on Windows leaves the folders named above. Delete them to remove everything.

## Your rights

I receive no data from the apps, so I have none that I could show, correct or delete. If you write to me, I use your
message only to answer you. For questions, or if you think something here is wrong, write to the address above. You can also
complain to a data protection authority.

## Changes

A new version of this page replaces this one. Its
[history](https://github.com/Kataglyphis/OmniAccelerANT/commits/develop/PRIVACY.md) shows every change.
