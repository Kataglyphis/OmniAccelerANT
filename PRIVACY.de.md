<!-- Aus privacy.toml gebaut. Dort ändern, dann privacy_facts.py --write aus ANTfrastructure starten. -->

# Datenschutzerklärung für OmniAccelerANT & ObservANT

Für die installierten Apps unter Windows, Linux und Android. Stand: 2. Januar 2027. [English](PRIVACY.md)

**Kurz gesagt:** Die Apps arbeiten auf deinen eigenen Geräten. Es gibt kein Konto und keine Werbung, und die Apps senden
mir nichts. Ein Baustein von Microsoft in den Windows-Apps kann
[an Microsoft berichten](#verbindungen-zu-anderen-firmen). Kamerabilder verlassen das Gerät nur, wenn du die Seite von
ObservANT auf einem anderen Gerät öffnest oder ObservANT selbst mit einem anderen Programm verbindest.

Verantwortlich: Jonas Heinle, [contact@jonasheinle.de](mailto:contact@jonasheinle.de)

## OmniAccelerANT, die App

| Daten | Was damit geschieht |
| --- | --- |
| Kamerabilder und Fotos | Die App sucht darin Menschen, Tiere und Dinge, auf deinem Gerät. Sie speichert und sendet die Bilder nicht. |
| Was sie gefunden hat | Bleibt höchstens eine Stunde im Arbeitsspeicher, damit der Assistent Fragen dazu beantworten kann. Beim Schließen der App ist es weg. |
| Chats mit einem Modell auf deinem Gerät | Bleiben auf deinem Gerät und werden nicht gespeichert. |
| Chats mit einem Server | Trägst du die Adresse eines Servers ein, gehen deine Nachrichten und das bisherige Gespräch dorthin. Was damit geschieht, bestimmt der Betreiber. Deinen API-Schlüssel speichert die App nicht. |
| Deine eigenen Dokumente (ab Version 2.7.0, Windows und Linux) | Wählst du unter *Dateien* einen Ordner, liest die App die Dokumente darin und behält ihren Text in einem Suchverzeichnis auf deinem Gerät. Nur ein Modell auf demselben Gerät darf daraus antworten. Deine Fragen und die Antworten werden nicht gespeichert. **Entfernen** an einem Ordner löscht, was dort gelesen wurde. |
| Sprache (nur Linux) | Wird auf deinem Gerät in Text umgewandelt. Die Aufnahme ist eine vorübergehende Datei und wird gelöscht, sobald der Text da ist. |
| Einstellungen | Sprache, Farben, Einstellungen der Erkennung und des Assistenten, in einer Datei auf deinem Gerät. |
| Fehler (ab Version 2.6.0) | Uhrzeit, Version der App, dein System und die Stelle im Programm, in einer Datei auf deinem Gerät. Auf der Seite über die App kannst du sie lesen und löschen. Sie wird nie gesendet. |

Unter Windows liegen die Dateien in `%APPDATA%\com.example\omni_accelerant`, das Suchverzeichnis deiner Dokumente in
`%LOCALAPPDATA%\com.example\omni_accelerant`.

## ObservANT, der Kameradienst

ObservANT beobachtet eine Kamera, solange es läuft. Unter Windows startet es, wenn du dich anmeldest, außer du schaltest
das ab.

| Daten | Wie lange sie bleiben |
| --- | --- |
| Das Livebild | Wird nicht gespeichert |
| Ein Bild und ein kurzes Video von jedem Besuch | Die letzten fünf Besuche |
| Wann jeder Besuch begann und wie lange er dauerte | 30 Tage. Ältere werden beim nächsten Besuch oder Neustart gelöscht. |
| Die letzten 20 Besuche mit der Art des Tiers oder Dings und seiner Stelle im Bild | Bis neuere Besuche sie ersetzen |
| Einstellungen, zum Beispiel der Name der Kamera | Bis du sie änderst |

Es reagiert auf Katzen, außer du wählst etwas anderes, zum Beispiel Hunde oder Menschen. **Bilder und Videos zeigen
alles, was zu sehen ist, auch Menschen.** Können andere ins Bild kommen, sag es ihnen und halte dich an das Recht an deinem Ort.

Unter Windows liegen die Dateien in `%LOCALAPPDATA%\omni-observant`, unter Linux in `/var/lib/omni-observant` oder
`~/.local/state/omni-observant`.

**Wer die Kamera sehen kann.** Jeder in deinem lokalen Netzwerk, der die Seite von ObservANT öffnet, sieht das Livebild, die
gespeicherten Bilder und die Besuche und kann Einstellungen ändern. Es gibt kein Passwort, und die Seite ist nicht
verschlüsselt, außer du richtest ein Zertifikat ein. Nutze es also nur in einem Netzwerk, dem du vertraust. Das
Installationsprogramm für Windows öffnet die Firewall nur für das lokale Netzwerk.

**Was du verbinden kannst.** All das ist aus, bis du es einrichtest:

- **Nachrichten** (`notify_url`): Zeit, Dauer und Art jedes Besuchs, wie sicher die Erkennung war und der Name der Kamera
  gehen an die Adresse, die du einträgst. Das Bild geht nicht mit, nur seine Adresse auf deiner Kamera.
- **Fragen zu den Besuchen** (`llm_base_url`): Deine Frage und Zahlen zu den Besuchen gehen an den Server, den du einträgst. Bilder nicht.
- **Andere Kameras** (`peers`): Die Kameras, die du einträgst, können Zustand, Besuche und Bilder voneinander lesen.

## Verbindungen zu anderen Firmen

### GitHub

- Wann: Du lädst in der App ein Modell herunter. Du öffnest in der App die Seite über die App, die nach einer neuen Version sieht (ab Version 2.4.0, dort abschaltbar). ObservANT unter Linux sucht jede Nacht nach Updates.
- Sie bekommt: Deine IP-Adresse und was abgerufen wurde
- [Ihre Datenschutzerklärung](https://docs.github.com/privacy)

### Hugging Face

- Wann: Du drückst auf das Mikrofon und lädst das Sprachmodell herunter (ab Version 2.7.0, nur Linux).
- Sie bekommt: Deine IP-Adresse und was abgerufen wurde. Nicht deine Stimme.
- [Ihre Datenschutzerklärung](https://huggingface.co/privacy)

### Microsoft

- Wann: Unter Windows nutzen die Apps DirectML von Microsoft, um die Erkennung auf der Grafikkarte auszuführen. Microsoft hat darin einen Nutzungsbericht eingebaut.
- Sie bekommt: Technische Daten zur Nutzung, zum Beispiel Grafikkarte und Fehler. Namen geben die Apps nicht weiter. Laut Lizenz von Microsoft können sie an Microsoft gesendet werden, und du kannst vieles davon abschalten, aber nicht alles. Die Windows-Einstellungen für Diagnosedaten stehen unter *Einstellungen → Datenschutz und Sicherheit → Diagnose und Feedback*. Ich bekomme sie nicht.
- [Ihre Datenschutzerklärung](https://aka.ms/privacy)

### Google

- Wann: Ein Browser spielt das Livebild von ObservANT ab, in den Versionen 2.3.0 bis 2.7.0. Der Browser fragt einen Server von Google (`stun.l.google.com`) nach seiner eigenen öffentlichen Adresse, was beim Aufbau der Verbindung hilft.
- Sie bekommt: Die IP-Adresse. Keine Bilder.
- [Ihre Datenschutzerklärung](https://policies.google.com/privacy)

Jede Firma behandelt diese Daten nach ihrer eigenen Datenschutzerklärung.

Um die Anfrage an Google abzuschalten, schreibe `"stunServers": []` in die Datei
`web\assets\assets\settings\webrtc_settings.json` von ObservANT.

## Deine Daten löschen

Beim Deinstallieren unter Windows bleiben die oben genannten Ordner liegen. Lösche sie, um alles zu entfernen.

## Deine Rechte

Ich bekomme keine Daten aus den Apps, habe also keine, die ich zeigen, berichtigen oder löschen könnte. Schreibst du mir,
nutze ich deine Nachricht nur, um dir zu antworten. Bei Fragen, oder wenn hier etwas nicht stimmt, schreib an die Adresse
oben. Du kannst dich auch bei einer Datenschutzbehörde beschweren.

## Änderungen

Eine neue Fassung dieser Seite ersetzt diese. Der
[Verlauf](https://github.com/Kataglyphis/OmniAccelerANT/commits/develop/PRIVACY.de.md) zeigt jede Änderung.
