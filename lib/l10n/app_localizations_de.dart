// ignore_for_file: deprecated_member_use

// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for German (`de`).
class AppLocalizationsDe extends AppLocalizations {
  AppLocalizationsDe([String locale = 'de']) : super(locale);

  @override
  String get aboutme => 'Über mich';

  @override
  String get aboutMeBlog => 'Zu meinem Blog';

  @override
  String get imageDetectionNativeHint =>
      'Eine Bilddatei wählen. Sie bleibt auf diesem Gerät: Der Rust-Kern erkennt hier.';

  @override
  String get imageDetectionFileType => 'Bilder';

  @override
  String imageDetectionNativeSummary(int count, String time) {
    return '$count gefunden in $time vom Rust-Kern';
  }

  @override
  String imageDetectionFailed(String message) {
    return 'Erkennung fehlgeschlagen: $message';
  }

  @override
  String get speechToTextHint =>
      'Einen kurzen Ausschnitt vom Mikrofon aufnehmen. Der Rust-Kern schreibt ihn hier ab, danach wird er gelöscht.';

  @override
  String get speechToTextRecord => 'Aufnehmen';

  @override
  String get speechToTextStop => 'Stoppen und abschreiben';

  @override
  String get speechToTextRecording => 'Aufnahme läuft … jetzt sprechen';

  @override
  String get speechToTextTranscribing => 'Wird abgeschrieben …';

  @override
  String get speechToTextTranscript => 'Transkript';

  @override
  String get speechToTextEmpty => 'Es wurde keine Sprache erkannt.';

  @override
  String get speechToTextNoMicrophone => 'Kein Mikrofon verfügbar.';

  @override
  String speechToTextFailed(String message) {
    return 'Sprache zu Text fehlgeschlagen: $message';
  }

  @override
  String get imageDetectionHint =>
      'Ein Bild wählen oder auf der Seite ablegen. Es bleibt in diesem Browser: Das Modell läuft hier.';

  @override
  String get imageDetectionPick => 'Bild wählen';

  @override
  String get imageDetectionExample => 'Beispiel ausprobieren';

  @override
  String get imageDetectionDetecting => 'Erkennung läuft …';

  @override
  String get inferenceModel => 'Modell';

  @override
  String get inferenceNodes => 'Knoten auf dem Provider';

  @override
  String get inferenceErrorModelMissing =>
      'das Modell ist hier nicht veröffentlicht';

  @override
  String get inferenceErrorModelHash =>
      'das Modell weicht von seiner veröffentlichten SHA-256 ab';

  @override
  String imageDetectionNothing(double threshold) {
    return 'Nichts ab $threshold gefunden.';
  }

  @override
  String imageDetectionSummary(int count, String time, String provider) {
    return '$count gefunden in $time auf der $provider';
  }

  @override
  String inferenceNodesOnProvider(int onProvider, int nodes) {
    return '$onProvider von $nodes';
  }

  @override
  String get inferenceBuild => 'ONNX-Runtime-Build';

  @override
  String get inferenceOrtVersion => 'ONNX Runtime';

  @override
  String get inferenceProvider => 'Läuft auf';

  @override
  String get inferenceProviderGpu => 'GPU (WebGPU)';

  @override
  String get inferenceProviderCpu => 'CPU (WebAssembly)';

  @override
  String get inferenceReason => 'Warum dieser Build';

  @override
  String get inferenceReasonJspiWebgpu =>
      'WebGPU hat einen Adapter geliefert, und der Browser kann WebAssembly JSPI.';

  @override
  String get inferenceReasonNoJspi =>
      'WebGPU hat einen Adapter geliefert, aber dem Browser fehlt WebAssembly JSPI.';

  @override
  String get inferenceReasonNoSecureContext =>
      'CPU: Die Seite ist kein sicherer Kontext (HTTPS), daher fehlt WebGPU.';

  @override
  String get inferenceReasonNoWebgpu => 'CPU: Dieser Browser hat kein WebGPU.';

  @override
  String get inferenceReasonNoAdapter =>
      'CPU: WebGPU hat keinen GPU-Adapter gefunden.';

  @override
  String get inferenceReasonAdapterError =>
      'CPU: Die Anfrage nach einem GPU-Adapter ist gescheitert.';

  @override
  String get inferenceReasonAdapterTimeout =>
      'CPU: Der GPU-Adapter hat nicht rechtzeitig geantwortet.';

  @override
  String get inferenceReasonRequested =>
      'Dieser Build wurde ausdrücklich gewählt.';

  @override
  String get inferenceAdapter => 'GPU-Adapter';

  @override
  String get inferenceAdapterNone => 'keiner';

  @override
  String get inferenceSecureContext => 'Sicherer Kontext';

  @override
  String get inferenceIsolated => 'Cross-Origin-isoliert';

  @override
  String get inferenceThreads => 'Threads';

  @override
  String get inferenceVerified => 'Dateien geprüft (SHA-256)';

  @override
  String get inferenceNotLoaded => 'noch nicht geladen';

  @override
  String get inferenceYes => 'ja';

  @override
  String get inferenceNo => 'nein';

  @override
  String get inferencePlanning => 'Dieser Browser wird geprüft …';

  @override
  String get inferenceErrorUnverifiable =>
      'ihre Dateien lassen sich ohne sicheren Kontext nicht prüfen';

  @override
  String get inferenceErrorHashMismatch =>
      'eine Datei weicht von ihrer veröffentlichten SHA-256 ab';

  @override
  String get inferenceErrorFetch => 'eine Datei ließ sich nicht herunterladen';

  @override
  String get inferenceErrorNotStaged =>
      'diese Seite veröffentlicht keinen ONNX-Runtime-Build für diesen Browser';

  @override
  String get inferenceErrorWorker => 'der Inferenz-Worker ist nicht gestartet';

  @override
  String get inferenceErrorPagePart =>
      'ein Teil dieser Seite ließ sich nicht laden';

  @override
  String get inferenceErrorTimeout =>
      'der Inferenz-Worker hat nicht rechtzeitig geantwortet';

  @override
  String get inferenceErrorNotWeb =>
      'sie läuft in der Browser-Version dieser App';

  @override
  String inferenceReasonUnknown(String code) {
    return 'Grund: $code';
  }

  @override
  String inferenceThreadsNotIsolated(int count) {
    return '$count (die Seite ist nicht Cross-Origin-isoliert)';
  }

  @override
  String inferenceAdapterSoftware(String label) {
    return '$label (Software)';
  }

  @override
  String inferenceUnavailable(String reason) {
    return 'Lokale Inferenz ist nicht verfügbar: $reason';
  }

  @override
  String get inferenceDetails => 'Technische Details';

  @override
  String inferenceErrorOther(String code, String message) {
    return '$code: $message';
  }

  @override
  String get webLicensesIntro =>
      'Alles, was diese Web-App ausliefert, aus ihrem eigenen Build gelesen: jede Komponente, ihre Lizenz und die Dateien, die sie abdeckt.';

  @override
  String webLicensesSummary(int files, int components) {
    return '$files Dateien in $components Komponenten';
  }

  @override
  String get webLicensesMissing =>
      'Dieser Build enthält kein Lizenzverzeichnis seiner Web-Dateien.';

  @override
  String get webLicensesTextFailed =>
      'Der Lizenztext konnte nicht geladen werden.';

  @override
  String webLicensesFiles(int count) {
    return 'Ausgelieferte Dateien ($count)';
  }

  @override
  String webLicensesIncludes(String names) {
    return 'Enthaltene Hinweise: $names';
  }

  @override
  String webLicensesSource(String url) {
    return 'Quelle: $url';
  }

  @override
  String get webLicensesGroupApp => 'Diese App';

  @override
  String get webLicensesGroupEngine => 'Flutter-Web-Engine';

  @override
  String get webLicensesGroupDart => 'Dart-Pakete';

  @override
  String get webLicensesGroupWasm => 'WebAssembly-Module';

  @override
  String get webLicensesGroupCargo => 'Rust-Crates in den WebAssembly-Modulen';

  @override
  String get webLicensesGroupOrt => 'ONNX Runtime Web';

  @override
  String get webLicensesGroupModels => 'KI-Modelle';

  @override
  String get webLicensesGroupFonts => 'Schriften';

  @override
  String get webLicensesGroupJavascript => 'JavaScript-Bibliotheken';

  @override
  String detectionInView(String what) {
    return '$what im Bild';
  }

  @override
  String detectionLastSeen(String when) {
    return 'Zuletzt gesehen: $when';
  }

  @override
  String get detectionNotSeenYet => 'Noch nichts gesehen';

  @override
  String get detectionLastArrival => 'Die letzte Ankunft';

  @override
  String get detectionArrivalVideo => 'Ankunft als Video ansehen';

  @override
  String get detectionEarlierVideos => 'Frühere Videos:';

  @override
  String get cameraNav => 'Kamera';

  @override
  String get cameraModeLive => 'Live';

  @override
  String get cameraModePhoto => 'Foto';

  @override
  String get cameraModeSettings => 'Einstellungen';

  @override
  String get detectionDevice => 'Gerät';

  @override
  String get devicesNav => 'Geräte';

  @override
  String get deviceTitle => 'ESP32-S3-Platine';

  @override
  String get deviceIntro =>
      'Eine kleine Platine am USB-Anschluss. Sie meldet hier ihren Zustand, und ihre LED lässt sich schalten.';

  @override
  String get deviceIntroCamera =>
      'Sobald die Kamera etwas erkennt, blitzt die LED auf.';

  @override
  String get deviceDesktopOnly =>
      'Die Verbindung zur Platine gibt es in der Desktop-App für Linux und Windows. Dieser Build hat keinen seriellen Anschluss.';

  @override
  String get deviceFailed => 'Mit der Platine gibt es ein Problem.';

  @override
  String get devicePort => 'Serieller Anschluss';

  @override
  String get devicePortNone => 'Kein serieller Anschluss gefunden';

  @override
  String get devicePortSelect => 'Anschluss wählen';

  @override
  String get devicePortRescan => 'Serielle Anschlüsse neu suchen';

  @override
  String get devicePortHint =>
      'Die Platine am USB-Anschluss einstecken und neu suchen. Sie erscheint als serielles Gerät von Espressif.';

  @override
  String devicePortCount(int boards, int ports) {
    String _temp0 = intl.Intl.pluralLogic(
      boards,
      locale: localeName,
      other: '$boards Espressif-Platinen',
      one: '1 Espressif-Platine',
      zero: 'Keine Espressif-Platine',
    );
    String _temp1 = intl.Intl.pluralLogic(
      ports,
      locale: localeName,
      other: '$ports seriellen Anschlüssen',
      one: '1 seriellen Anschluss',
    );
    return '$_temp0 an $_temp1';
  }

  @override
  String get deviceConnect => 'Verbinden';

  @override
  String get deviceDisconnect => 'Trennen';

  @override
  String get deviceConnected => 'Verbunden';

  @override
  String get deviceConnecting => 'Verbinde …';

  @override
  String get deviceDisconnected => 'Nicht verbunden';

  @override
  String get deviceError => 'Fehler';

  @override
  String get deviceUptime => 'Laufzeit';

  @override
  String get deviceFreeHeap => 'Freier Speicher';

  @override
  String get deviceTemperature => 'Chip-Temperatur';

  @override
  String get deviceBootButton => 'BOOT-Taste';

  @override
  String get deviceButtonDown => 'gedrückt';

  @override
  String get deviceButtonUp => 'losgelassen';

  @override
  String get deviceDetections => 'Letzte Erkennungen';

  @override
  String get deviceCamera => 'Kamera der Platine';

  @override
  String get deviceCameraNothing => 'noch keine Treffer';

  @override
  String deviceCameraHits(int count, int percent) {
    return '$count Treffer, $percent %';
  }

  @override
  String devicePing(String id) {
    return 'Ping (letzte ID $id)';
  }

  @override
  String get deviceLedNote =>
      'Die Platine zeigt jede Farbe als An und Schwarz als Aus. Eine Erkennung lässt die LED 120 bis 300 ms aufblitzen.';

  @override
  String get deviceWebSerialMissing =>
      'Dieser Browser hat kein Web Serial. Öffne die Seite in Chromium, Chrome oder Edge, über HTTPS oder auf localhost; Firefox und Safari erreichen die Platine nicht.';

  @override
  String get deviceWebSerialAdd => 'Platine hinzufügen';

  @override
  String get deviceWebSerialHint =>
      'Platine hinzufügen: Der Browser fragt, welchen seriellen Port diese Seite öffnen darf.';

  @override
  String get cameraNotReachable =>
      'Hier antwortet keine ObservANT-Kamera. Diese Einstellungen gibt es auf der Seite einer ObservANT-Kamera.';

  @override
  String get cameraRotation => 'Drehung';

  @override
  String get cameraSensitivity => 'Empfindlichkeit der Erkennung';

  @override
  String get cameraSensitivityHelp =>
      'Höher heißt weniger Fehlalarme; niedriger erkennt auch bei schlechtem Licht.';

  @override
  String get cameraName => 'Name';

  @override
  String get cameraSave => 'Speichern';

  @override
  String get cameraSaved => 'Gespeichert';

  @override
  String get cameraSaveFailed => 'Konnte nicht speichern';

  @override
  String get cameraInfo => 'Kamera-Info';

  @override
  String get cameraDevice => 'Kamera';

  @override
  String get cameraResolution => 'Auflösung';

  @override
  String get cameraFrameRate => 'Bildrate';

  @override
  String get cameraRunsOn => 'Das Modell läuft auf';

  @override
  String get cameraRunsOnHelp =>
      'Automatisch überlässt ObservANT die Wahl. Das Bild läuft weiter, während das Modell umzieht.';

  @override
  String get cameraDeviceAutomatic => 'Automatisch';

  @override
  String get cameraDeviceFind =>
      'Suchen, was der Rechner dieser Kamera bietet; das kann einige Sekunden dauern';

  @override
  String get cameraDeviceSwitching => 'Wechselt …';

  @override
  String cameraDeviceFailed(String reason) {
    return 'Das gewählte Gerät funktioniert hier nicht, darum läuft das Modell auf einem anderen: $reason';
  }

  @override
  String cameraDeviceRefused(String device, String reason) {
    return 'Hier nicht nutzbar: $device. $reason';
  }

  @override
  String get cameraDevicesUnknown => 'Die Kamera hat ihre Geräte nicht genannt';

  @override
  String get cameraDetection => 'Erkennung';

  @override
  String get cameraOn => 'an';

  @override
  String get cameraOff => 'aus';

  @override
  String get cameraModelRuns => 'Modellläufe';

  @override
  String get cameraVisits => 'Gezählte Besuche';

  @override
  String cameraLastScore(int percent) {
    return 'Letzte Erkennung: $percent %';
  }

  @override
  String observantProblem(String problem) {
    return 'Die Kamera hat ein Problem: $problem';
  }

  @override
  String get cameraProblem => 'Problem';

  @override
  String get cameraFalseAlarm => 'Fehlalarm';

  @override
  String get cameraFalseAlarmHelp =>
      'Die markierte Stelle wird ab jetzt ignoriert, etwa ein Wäscheständer, den die Kamera für eine Katze hält.';

  @override
  String cameraIgnoredSpots(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count Stellen werden ignoriert (grau in der Vorschau)',
      one: '1 Stelle wird ignoriert (grau in der Vorschau)',
    );
    return '$_temp0';
  }

  @override
  String get cameraWatchAgain => 'Wieder beachten';

  @override
  String observantUnreachable(String time) {
    return 'Kamera nicht erreichbar seit $time';
  }

  @override
  String detectionAllVisits(int count) {
    return 'Alle $count Besuche';
  }

  @override
  String get detectionFewerVisits => 'Weniger Besuche';

  @override
  String get observantOthers => 'Andere Kameras';

  @override
  String get observantPeerUnreachable => 'Nicht erreichbar';

  @override
  String get cameraVersion => 'Version';

  @override
  String get cameraPrivacy => 'Privatsphäre-Filter';

  @override
  String get cameraPrivacyPixelate =>
      'verpixelt alles außer den erkannten Tieren (in der Einstellungsdatei gesetzt)';

  @override
  String get cameraPrivacyOff => 'aus (in der Einstellungsdatei gesetzt)';

  @override
  String get cameraClasses => 'Was erkannt wird';

  @override
  String get cameraAddClass => 'Klasse hinzufügen';

  @override
  String get cameraClassesHelp =>
      'Besuche, Benachrichtigungen und Rahmen zählen diese Objekte (COCO-Klassen; Katze ist der Standard). Eine Änderung gilt ab dem nächsten Modelllauf. Der Privatsphäre-Filter lässt jedes davon scharf, auch Personen.';

  @override
  String get cameraClassesLocked =>
      'Der Privatsphäre-Filter ist an, darum lässt sich das nur in der Einstellungsdatei (observant.toml) ändern.';

  @override
  String get cameraRetry => 'Erneut versuchen';

  @override
  String get detectionTooDark =>
      'Zu dunkel: die Kamera sieht schwarz und erkennt nichts';

  @override
  String get devStats => 'Statistik';

  @override
  String get devStatsNone =>
      'Noch keine Zahlen: die Kamera meldet keine, und der Browser spielt nichts ab.';

  @override
  String get devStatsCamera => 'Kamera';

  @override
  String devStatsCameraValue(String fps, String configured) {
    return '$fps von $configured fps';
  }

  @override
  String get devStatsModel => 'Erkennung';

  @override
  String devStatsModelValue(String ms, String rate) {
    return '$ms ms pro Lauf, $rate Läufe/s';
  }

  @override
  String get devStatsCpu => 'CPU';

  @override
  String devStatsCpuValue(String percent, String cores, String load) {
    return '$percent % eines Kerns, $cores Kerne, Last $load';
  }

  @override
  String get devStatsMemory => 'Arbeitsspeicher';

  @override
  String get devStatsTemperature => 'Temperatur';

  @override
  String get devStatsUptime => 'Läuft seit';

  @override
  String devStatsUptimeValue(String hours, String minutes) {
    return '$hours h $minutes min';
  }

  @override
  String get devStatsViewers => 'Zuschauer';

  @override
  String get devStatsBrowser => 'Dieser Browser';

  @override
  String devStatsBrowserValue(String fps, String size, String dropped) {
    return '$fps fps, $size, $dropped verworfen';
  }

  @override
  String get observantPixelated =>
      'Privatsphäre-Filter an: alles außer den erkannten Tieren ist verpixelt';

  @override
  String get cameraRecentDetections => 'Letzte Erkennungen';

  @override
  String get cameraRecentDetectionsHelp =>
      'War eine davon ein Fehlalarm? Markieren Sie sie, und die Kamera ignoriert diese Stelle ab jetzt.';

  @override
  String get cameraWasFalseAlarm => 'Fehlalarm';

  @override
  String get cameraSpotIgnored => 'Wird ignoriert';

  @override
  String cameraScoreValue(int percent) {
    return 'Eine Erkennung zählt ab $percent % Sicherheit';
  }

  @override
  String get cameraRotateLeft => 'Bild nach links drehen';

  @override
  String get cameraRotateRight => 'Bild nach rechts drehen';

  @override
  String detectionVideoFrom(String time) {
    return 'Video von $time';
  }

  @override
  String detectionRecentVisits(String visits) {
    return 'Letzte Besuche: $visits';
  }

  @override
  String detectionVisitStay(String time, String minutes) {
    return '$time ($minutes Min.)';
  }

  @override
  String get webrtcConnecting => 'Verbinde mit dem Signalisierungsserver';

  @override
  String get webrtcWaitingForCamera => 'Warte auf eine Kamera';

  @override
  String get webrtcNegotiating => 'Der Videostream wird ausgehandelt';

  @override
  String get webrtcStreaming => 'Wird übertragen';

  @override
  String get webrtcFailed => 'Der Stream konnte nicht gestartet werden';

  @override
  String get webrtcWebOnly => 'Der WebRTC-Stream läuft nur in der Web-App.';

  @override
  String webrtcSignallingLost(int ms) {
    return 'Verbindung zum Signalisierungsserver verloren – neuer Versuch in $ms ms.';
  }

  @override
  String get webrtcCameraGone => 'Die Kamera ist offline gegangen.';

  @override
  String webrtcNoSession(String camera) {
    return 'Konnte keine Sitzung für die Kamera $camera öffnen.';
  }

  @override
  String get webrtcPeerError =>
      'Die Verbindung meldete einen Fehler. Ist die Kamera ein anderes Gerät, prüfen Sie, ob der WebRTC-UDP-Bereich es erreicht.';

  @override
  String get webrtcPeerNotStarted =>
      'Die Verbindung konnte nicht gestartet werden.';

  @override
  String get webrtcNoCamera =>
      'Der Signalisierungsserver läuft, aber keine Kamera hat sich gemeldet. Starten Sie kataglyphis_observant auf dem Kamerarechner.';

  @override
  String get webrtcExchangingCandidates =>
      'ICE-Kandidaten werden ausgetauscht.';

  @override
  String get webrtcNoPicture =>
      'Die Kamera antwortet, aber ihr Video kommt nicht an. Oft sperrt es eine Firewall, ein Gast-WLAN oder ein VPN. Diese Seite versucht es weiter.';

  @override
  String get webrtcSeeConsole =>
      'Den zugrunde liegenden Fehler zeigt die Browser-Konsole.';

  @override
  String get visitStats => 'Besuche';

  @override
  String visitStatsNone(int days) {
    return 'Keine Besuche in den letzten $days Tagen.';
  }

  @override
  String visitStatsSummary(int today, int total, int days) {
    return '$today heute, $total in $days Tagen';
  }

  @override
  String visitStatsAverageStay(String minutes) {
    return 'Im Schnitt $minutes min geblieben';
  }

  @override
  String get visitStatsPerDay => 'Pro Tag';

  @override
  String get visitStatsPerHour => 'Nach Uhrzeit';

  @override
  String get assistantNav => 'Assistent';

  @override
  String get aiSettings => 'Modell und Einstellungen';

  @override
  String get aiWhoAnswers => 'Wer soll im Chat und beim Agenten antworten?';

  @override
  String get aiSourceEndpoint => 'Ein Server';

  @override
  String get aiSourceLocal => 'Dieses Gerät';

  @override
  String get aiLocalUnavailable =>
      'Auf diesem Gerät läuft noch kein Sprachmodell, deshalb muss ein Server antworten.';

  @override
  String get aiServerAsk =>
      'Gib die Adresse des Servers ein, der dir antworten soll.';

  @override
  String get aiServerAddress => 'Adresse des Servers';

  @override
  String get aiServerModel => 'Name des Modells darauf';

  @override
  String get aiServerUse => 'Diesen Server verwenden';

  @override
  String get aiServerInvalid =>
      'Das ist keine Adresse eines Servers. So sieht eine aus: http://192.0.2.10:8080';

  @override
  String get aiServerFirst => 'Erst einen Server eintragen';

  @override
  String get epProbe =>
      'Ausführungsanbieter suchen, die dieses Paket auf diesem Rechner lädt';

  @override
  String get aiProvider => 'Ausführungsanbieter';

  @override
  String get aiBaseUrl => 'Basis-URL (ohne /v1)';

  @override
  String get aiModel => 'Modell';

  @override
  String get aiApiKey => 'API-Schlüssel';

  @override
  String get aiSystemPrompt => 'Systemprompt';

  @override
  String get aiMaxTokens => 'Höchstens neue Tokens';

  @override
  String get aiTemperature => 'Temperatur';

  @override
  String get aiSeed => 'Seed (leer: jedes Mal eine neue Antwort)';

  @override
  String get aiJsonSchema => 'JSON-Schema der Antwort (leer: freier Text)';

  @override
  String get aiStop => 'Stoppzeichenfolgen, eine pro Zeile';

  @override
  String get aiClear => 'Neues Gespräch';

  @override
  String aiError(String detail) {
    return 'Das Modell ist fehlgeschlagen: $detail';
  }

  @override
  String get aiErrorModelLoad =>
      'Das Modell ließ sich nicht laden; bitte den Modellordner prüfen.';

  @override
  String get aiErrorPagePart =>
      'Ein Teil dieser Seite ließ sich nicht laden; bitte erneut fragen oder die Seite neu laden.';

  @override
  String get aiErrorLibrary =>
      'Diese Version kann kein Modell selbst ausführen; bitte einen Server nutzen.';

  @override
  String get aiErrorProvider =>
      'Das gewählte Gerät gibt es hier nicht; bitte CPU wählen.';

  @override
  String get aiErrorEndpoint =>
      'Der Server hat nicht richtig geantwortet; bitte Adresse und Betrieb prüfen.';

  @override
  String get aiErrorTimedOut =>
      'Der Server hat zu lange für die Antwort gebraucht; bitte erneut oder kürzer fragen.';

  @override
  String get aiErrorTokenizer =>
      'Der Tokenizer des Modells ist fehlgeschlagen; der Modellordner ist vielleicht unvollständig.';

  @override
  String get aiErrorChatTemplate =>
      'Die Chat-Vorlage des Modells ließ sich nicht anwenden; vielleicht ist es kein Chat-Modell.';

  @override
  String get aiErrorEncode =>
      'Die Frage ließ sich nicht für das Modell kodieren.';

  @override
  String get aiErrorGeneration =>
      'Das Modell ist beim Antworten mit einem Fehler abgebrochen.';

  @override
  String get aiErrorStreamLine =>
      'Der Server hat einen zu großen Teil seiner Antwort geschickt.';

  @override
  String get aiErrorJsonSchema =>
      'Diese Modellversion kann kein JSON-Schema einhalten; bitte das Schema leer lassen.';

  @override
  String get aiErrorEmbeddings =>
      'Dieses Modell kann keine Embeddings erzeugen.';

  @override
  String get aiErrorInvalid =>
      'Die Anfrage wurde abgelehnt; bitte die Einstellungen prüfen.';

  @override
  String get aiErrorContextLength =>
      'Das Gespräch ist zu lang für das Modell; bitte leeren oder weniger neue Tokens erlauben.';

  @override
  String get aiErrorNoAnswer =>
      'Das Modell hat keine Antwort gegeben; bitte erneut oder anders fragen.';

  @override
  String get visitQuestions => 'Fragen zu den Besuchen';

  @override
  String get visitQuestionsSummarise => 'Heute zusammenfassen';

  @override
  String get visitQuestionsHint =>
      'Die Antworten stammen aus den Besuchszahlen. Ein Sprachmodell kann sich irren, und es sieht das Bild nicht.';

  @override
  String get visitQuestionsFacts => 'Was das Modell erfahren hat';

  @override
  String get visitQuestionsNoVisits => 'Heute keine Besuche.';

  @override
  String get visitQuestionsUnreachable => 'Die Kamera hat nicht geantwortet.';

  @override
  String visitQuestionsFailed(String reason) {
    return 'Die Kamera konnte nicht antworten: $reason';
  }

  @override
  String visitQuestionsAnsweredBy(String source) {
    return 'Geantwortet hat $source';
  }

  @override
  String visitQuestionsByLocal(String model) {
    return 'das eigene Modell der Kamera ($model)';
  }

  @override
  String visitQuestionsByEndpoint(String model) {
    return 'der Endpunkt der Kamera ($model)';
  }

  @override
  String visitQuestionsApproval(String name, String arguments) {
    return 'Das Modell der Kamera möchte $name mit $arguments ausführen.';
  }

  @override
  String visitQuestionsApproved(String name) {
    return 'Erlaubt: $name';
  }

  @override
  String visitQuestionsDenied(String name) {
    return 'Abgelehnt: $name';
  }

  @override
  String get observantHostedTitle => 'Deine ObservANT-Kamera verbinden';

  @override
  String get observantHostedHelp =>
      'ObservANT macht aus einem kleinen Rechner mit Kamera eine Katzenkamera. Läuft eine bei dir zu Hause, trage hier ihre Adresse ein, etwa http://catcam.local:8080.';

  @override
  String get observantAddressTitle => 'ObservANT-Adresse';

  @override
  String get observantAddressHelp =>
      'Leer: das ObservANT, das diese Seite ausliefert. Eine andere Kamera: ihre Adresse, etwa http://catcam.local:8080.';

  @override
  String get observantAddressLabel => 'Adresse';

  @override
  String get observantAddressConnect => 'Verbinden';

  @override
  String get observantAddressClear => 'Leeren';

  @override
  String get observantAddressCheckAgain => 'Erneut prüfen';

  @override
  String get observantAddressOpenOwn => 'Eigene Seite der Kamera öffnen';

  @override
  String get observantAddressOwn =>
      'Keine Adresse gesetzt: Diese Seite liest das ObservANT, das sie ausliefert.';

  @override
  String observantAddressChecking(String address) {
    return 'Frage $address …';
  }

  @override
  String observantAddressPrompting(String address) {
    return 'Chrome fragt, ob diese Website Geräte in Ihrem lokalen Netzwerk erreichen darf. Wählen Sie Zulassen, um $address zu lesen.';
  }

  @override
  String observantAddressConnected(
    String name,
    String version,
    String address,
  ) {
    return 'Verbunden mit $name (ObservANT $version) unter $address.';
  }

  @override
  String get observantAddressRemoteLimits =>
      'Einer anderen Seite gibt ObservANT Status, Besuche und Bilder. Livebild, Einstellungen und Fragen gehen auf der eigenen Seite der Kamera: ObservANT nimmt sie nur von dort an.';

  @override
  String get observantAddressNotUrl => 'Das ist keine Adresse.';

  @override
  String get observantAddressScheme =>
      'Beginnen Sie mit http:// oder https://.';

  @override
  String get observantAddressNoHost =>
      'Die Adresse braucht einen Host, etwa catcam.local.';

  @override
  String get observantAddressCredentials =>
      'Lassen Sie Benutzer und Passwort weg.';

  @override
  String get observantAddressPath =>
      'Nur die Adresse der Kamera: kein Pfad, keine Abfrage, kein #.';

  @override
  String get observantAddressPort =>
      'Der Port muss zwischen 1 und 65535 liegen.';

  @override
  String get observantMixedContentTitle =>
      'Blockiert: Diese https-Seite kann keine http-Adresse erreichen (gemischte Inhalte)';

  @override
  String observantMixedContentBody(String address) {
    return 'Browser blockieren jede Anfrage einer über https geladenen Seite an eine reine http-Adresse, daher wurde $address nicht gefragt. Entweder:';
  }

  @override
  String get observantMixedContentFixHttps =>
      'ObservANT über https ausliefern (scripts/linux/observant/serve.sh oder ein Reverse Proxy, dessen Name in allowed_hosts von ObservANT steht) und seine https://-Adresse eintragen, oder';

  @override
  String observantMixedContentFixHttp(String address) {
    return 'die App im eigenen Netz über http öffnen: Die eigene Seite der Kamera unter $address liefert sie aus.';
  }

  @override
  String observantLocalNetworkRefused(String address) {
    return 'Der Zugriff auf das lokale Netzwerk ist für diese Website blockiert, daher verweigert Chrome jede Anfrage an $address. Zum Erlauben: auf das Symbol links neben der Adressleiste klicken, Website-Einstellungen öffnen, Zugriff auf lokales Netzwerk auf Zulassen stellen und erneut prüfen.';
  }

  @override
  String observantAddressUnreachable(String address, String origin) {
    return '$address gab keine Antwort, die diese Seite lesen darf. Prüfen Sie die Adresse und ob ObservANT dort läuft. ObservANT antwortet einer anderen Seite nur, wenn deren Ursprung $origin in seiner read_origins-Liste steht.';
  }

  @override
  String get observantUnreachableLocalNetwork =>
      'Falls Chrome nach dem Zugriff auf das lokale Netzwerk gefragt hat und die Frage geschlossen wurde, erneut prüfen und Zulassen wählen.';

  @override
  String observantTimedOut(String address, String seconds) {
    return '$address hat nicht innerhalb von $seconds s geantwortet.';
  }

  @override
  String observantRefusedStatus(String address, String status, String reason) {
    return '$address lehnte mit HTTP $status ab: $reason';
  }

  @override
  String observantNotObservant(String address) {
    return '$address hat geantwortet, aber nicht als ObservANT-Kamera.';
  }

  @override
  String get cameraDetectionTitle => 'Deine Kamera';

  @override
  String get cameraDetectionHint =>
      'Das Modell erkennt Personen, Tiere und Gegenstände live im Bild deiner Kamera. Das Bild bleibt in diesem Browser.';

  @override
  String get cameraDetectionStart => 'Auf meiner Kamera erkennen';

  @override
  String get cameraDetectionLoading =>
      'Das Modell wird geladen. Beim ersten Mal dauert das einen Moment.';

  @override
  String get cameraDetectionStop => 'Kamera stoppen';

  @override
  String cameraDetectionRate(String fps, int ms, int count) {
    return '$fps fps · $ms ms pro Bild · $count gefunden';
  }

  @override
  String get cameraRefusedInsecure =>
      'Die Kamera braucht eine sichere Seite (https oder localhost).';

  @override
  String get cameraRefusedUnsupported =>
      'Dieser Build hat keine Browser-Kamera.';

  @override
  String get cameraRefusedDenied =>
      'Die Kamera wurde abgelehnt. Erlaube sie dieser Seite in den Website-Einstellungen des Browsers.';

  @override
  String get cameraRefusedNoCamera =>
      'Keine Kamera angeschlossen, oder die gewählte ist weg.';

  @override
  String get cameraRefusedInUse => 'Ein anderes Programm nutzt die Kamera.';

  @override
  String get cameraRefusedOverconstrained =>
      'Die Kamera kann die verlangte Größe nicht liefern.';

  @override
  String cameraRefusedOther(String message) {
    return 'Die Kamera startete nicht: $message';
  }

  @override
  String get aiAdvanced => 'Erweitert';

  @override
  String get aiTopK => 'Top-k (0 behält jedes Token)';

  @override
  String get aiTopP => 'Top-p';

  @override
  String get aiBrowserBackend => 'Läuft auf';

  @override
  String get aiBrowserBackendAuto =>
      'Automatisch: WebGPU auf einer echten GPU, sonst die CPU';

  @override
  String get aiBrowserBackendWebgpu => 'WebGPU';

  @override
  String get aiBrowserBackendCpu => 'CPU (WebAssembly)';

  @override
  String get aiBrowserTitle => 'Ein Sprachmodell, das im Browser läuft';

  @override
  String get aiBrowserPrivate => 'Keine Eingabe verlässt dieses Gerät.';

  @override
  String get aiModelSmolLm => 'Klein und schnell, antwortet nur auf Englisch.';

  @override
  String get aiModelQwen =>
      'Antwortet auch auf Deutsch und hilft dem Agenten, ist aber ein größerer Download.';

  @override
  String aiBrowserKept(String backend) {
    return 'Einmal geladen, danach im Cache des Browsers. Läuft auf $backend.';
  }

  @override
  String aiBrowserLoad(int megabytes) {
    return 'Modell laden ($megabytes MB)';
  }

  @override
  String aiBrowserLoading(int done, int total) {
    return 'Laden und prüfen: $done von $total MB';
  }

  @override
  String aiBrowserLoaded(String backend) {
    return 'Modell geladen und per SHA-256 geprüft; läuft auf $backend';
  }

  @override
  String aiBrowserLowMemory(String gigabytes) {
    return 'Dieses Gerät meldet $gigabytes GB Speicher; das Modell kann den Tab verlangsamen oder abstürzen lassen.';
  }

  @override
  String get aiBrowserLowMemoryIos =>
      'iOS schließt Tabs, die viel Speicher brauchen; das Modell kann diesen Tab neu laden lassen.';

  @override
  String aiBrowserFailed(String detail) {
    return 'Das Browser-Modell ist nicht verfügbar: $detail';
  }

  @override
  String get aiBrowserLoadFirst => 'Erst das Modell laden';

  @override
  String get aiBrowserExamples => 'Zum Ausprobieren:';

  @override
  String get aiModelsTitle => 'Sprachmodelle auf diesem Gerät';

  @override
  String get aiModelsNote =>
      'Lade eines einmal herunter, dann antwortet es ohne Internet. Nichts, was du schreibst, verlässt dieses Gerät.';

  @override
  String aiModelSize(String name, int megabytes) {
    return '$name: $megabytes MB';
  }

  @override
  String aiModelSizeUnknown(String name) {
    return '$name: Größe noch unbekannt';
  }

  @override
  String aiModelOnGraphics(String name) {
    return '$name für die Grafikkarte';
  }

  @override
  String get aiModelDownload => 'Herunterladen';

  @override
  String get aiModelUse => 'Verwenden';

  @override
  String get aiModelInUse => 'In Verwendung';

  @override
  String get aiModelCancel => 'Download abbrechen';

  @override
  String aiModelDownloading(int done, String total) {
    return 'Laden und prüfen: $done von $total MB';
  }

  @override
  String get aiModelNone => 'Erst ein Modell herunterladen';

  @override
  String aiModelFailedHash(String detail) {
    return 'Der Download hat die SHA-256-Prüfung nicht bestanden und wurde gelöscht: $detail';
  }

  @override
  String aiModelFailedNetwork(String detail) {
    return 'Der Download ist fehlgeschlagen: $detail';
  }

  @override
  String aiModelFailedArchive(String detail) {
    return 'Das Modellarchiv wurde abgelehnt: $detail';
  }

  @override
  String aiModelFailedStorage(String detail) {
    return 'Das Modell konnte nicht gespeichert werden: $detail';
  }

  @override
  String get aiModelFailedCancelled =>
      'Der Download wurde abgebrochen; nichts wurde behalten.';

  @override
  String aiModelFailedUnsupported(String detail) {
    return 'Dieser Build kann keine Modelle herunterladen: $detail';
  }

  @override
  String get aiModeChat => 'Chat';

  @override
  String get aiModeAgent => 'Agent';

  @override
  String get aiModeDictation => 'Diktat';

  @override
  String get aiAgentNote =>
      'Der Agent liest den Status von Kamera, Erkennung und Platine. Vor jeder Änderung fragt er.';

  @override
  String get aiAgentPrompt => 'Den Agenten fragen';

  @override
  String aiAgentLocal(String name) {
    return '$name auf diesem Gerät';
  }

  @override
  String aiAgentServer(String address) {
    return 'der Server $address';
  }

  @override
  String aiAgentNoTools(String name) {
    return 'Der Agent braucht ein Modell, das nachsehen und etwas ändern kann, und $name kann das nicht.';
  }

  @override
  String get aiAgentOtherModel => 'Erst ein anderes Modell wählen';

  @override
  String aiAgentUseModel(String name) {
    return '$name verwenden';
  }

  @override
  String aiAgentAnsweredBy(String source) {
    return 'Geantwortet hat $source';
  }

  @override
  String aiAnswersFrom(String source) {
    return 'Es antwortet $source.';
  }

  @override
  String aiAgentBrowser(String name) {
    return '$name in diesem Browser';
  }

  @override
  String get aiAgentObservantNote =>
      'Hier kann er auch die Einstellungen von ObservANT ändern.';

  @override
  String get stopButton => 'Stopp';

  @override
  String get startButton => 'Start';

  @override
  String get retryButton => 'Erneut versuchen';

  @override
  String get openSettingsButton => 'Einstellungen öffnen';

  @override
  String get testPatternSource => 'Testbild';

  @override
  String get webcamSource => 'Webcam';

  @override
  String get thresholdLabel => 'Schwelle';

  @override
  String get boardHeading => 'Platine';

  @override
  String get statusLedLabel => 'Status-LED';

  @override
  String get applyButton => 'Übernehmen';

  @override
  String get pulseButton => 'Impuls 0,5 s';

  @override
  String get offButton => 'Aus';

  @override
  String noFramesFor(int seconds) {
    return 'Läuft • seit $seconds s ohne Bild';
  }

  @override
  String classCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count Klassen',
      one: '1 Klasse',
    );
    return '$_temp0';
  }

  @override
  String streamDetectionOff(String reason) {
    return 'Erkennung aus: $reason';
  }

  @override
  String get streamDetectionNoModel =>
      'Diese APK enthält keinen Detektor, daher wird nichts erkannt';

  @override
  String get streamStarting => 'Startet';

  @override
  String get streamPlaying => 'Läuft';

  @override
  String get streamPaused => 'Angehalten';

  @override
  String streamNoSourceWorked(String sources, String error) {
    return 'Keine Videoquelle hat funktioniert (versucht: $sources). Letzter Fehler: $error';
  }

  @override
  String streamSourceFailed(String error) {
    return 'Diese Videoquelle funktioniert nicht: $error';
  }

  @override
  String streamCommandFailed(String error) {
    return 'Der Player hat nicht reagiert: $error';
  }

  @override
  String streamDied(String error) {
    return 'Das Bild ist stehen geblieben: $error';
  }

  @override
  String get cameraStopped => 'Gestoppt';

  @override
  String detectionFound(int count) {
    return '$count gefunden';
  }

  @override
  String get classesAll => 'Alle Klassen';

  @override
  String detectionSummary(int count, String objects) {
    return '$count gefunden: $objects';
  }

  @override
  String get detectionNone => 'Nichts gefunden';

  @override
  String get profilingNav => 'Profiling';

  @override
  String get profilingTitle => 'Wohin die Zeit geht';

  @override
  String get profilingHint =>
      'Starte die Aufzeichnung, öffne die Seite, die du messen willst, komm dann hierher zurück und stoppe sie. Die Frames dieser Seite zählen nicht mit. Die Aufzeichnung kostet selbst etwas Zeit. Die Release-Version enthält nichts davon.';

  @override
  String get profilingDebugBuild =>
      'Debug-Build: Die Oberfläche und der eigene Code der App brauchen hier viel länger als in der Release-Version. Miss mit flutter run --profile.';

  @override
  String get profilingNoCore =>
      'Der Rust-Kern misst in diesem Build nicht. Deshalb fehlen Threads, Auslastung, Operationen und die Schritte der Kamera.';

  @override
  String get profilingNoCoreWeb =>
      'Ein Browser verrät weder Threads noch Auslastung und auch keine Operationen.';

  @override
  String get profilingRecord => 'Aufzeichnen';

  @override
  String get profilingRecordAgain => 'Neu aufzeichnen';

  @override
  String get profilingStop => 'Stoppen';

  @override
  String get profilingExport => 'Trace exportieren';

  @override
  String profilingRecording(int seconds) {
    return 'Aufzeichnung läuft, $seconds s';
  }

  @override
  String profilingRecorded(int seconds) {
    return '$seconds s aufgezeichnet. Den exportierten Trace öffnet ui.perfetto.dev.';
  }

  @override
  String profilingCovered(int seconds) {
    return 'Einzelne Frames und Kameraschritte sind nur aus den letzten $seconds s erhalten, auch im Trace. Die Verläufe und die Antworten des Sprachmodells umfassen die ganze Aufzeichnung.';
  }

  @override
  String get profilingEmpty => 'Noch nichts aufgezeichnet.';

  @override
  String profilingExportFailed(String message) {
    return 'Der Trace konnte nicht gespeichert werden: $message';
  }

  @override
  String get profilingFrames => 'Gezeichnete Frames';

  @override
  String profilingOverBudget(String time) {
    return 'Frames über dem Budget von $time';
  }

  @override
  String profilingBudget(String time, int hertz) {
    return 'Budget $time bei $hertz Hz';
  }

  @override
  String profilingBudgetAssumed(String time, int hertz) {
    return 'Budget $time bei angenommenen $hertz Hz';
  }

  @override
  String get profilingDetectionMedian => 'Erkennung je Bild, Median';

  @override
  String get profilingFps => 'Bilder durchs Modell pro Sekunde, Median';

  @override
  String get profilingFpsAtMostTwo =>
      'Bilder durchs Modell pro Sekunde, Median (höchstens 2)';

  @override
  String get profilingFirstToken => 'Erstes Token, letzte Antwort';

  @override
  String get profilingTokensPerSecond => 'Tokens pro Sekunde, letzte Antwort';

  @override
  String get profilingChartsHint =>
      'Alle Verläufe zeigen dieselben Sekunden, vom Start der Aufzeichnung an. Fallen mehrere Werte auf einen Punkt, zeigt er den höchsten.';

  @override
  String get profilingAnswer => 'Das Sprachmodell antwortet';

  @override
  String get profilingFrameChart => 'Frame-Zeiten';

  @override
  String get profilingDetectionChart => 'Erkennung je Kamerabild';

  @override
  String get profilingSteps => 'Zeit je Schritt, in Millisekunden';

  @override
  String get profilingStepsHint =>
      'Vergangene Zeit, Warten eingeschlossen. Anteil heißt: wie viel der aufgezeichneten Zeit der Schritt lief. Die Schritte laufen nebeneinander auf mehreren Threads, deshalb ergeben die Anteile zusammen nicht 100 %.';

  @override
  String get profilingStep => 'Schritt';

  @override
  String get profilingCount => 'Anzahl';

  @override
  String get profilingShare => 'Anteil';

  @override
  String get profilingMedian => 'Median';

  @override
  String get profilingP90 => '90. Perzentil';

  @override
  String get profilingP99 => '99. Perzentil';

  @override
  String get profilingMax => 'Längste';

  @override
  String get profilingTotal => 'Summe';

  @override
  String get profilingStepUiBuild => 'Oberfläche: Frame aufbauen';

  @override
  String get profilingStepRaster => 'Oberfläche: Frame zeichnen';

  @override
  String get profilingStepDetection => 'Erkennung samt Modellschritten';

  @override
  String get profilingStepAnswer => 'Sprachmodell: ganze Antwort';

  @override
  String get profilingStepCapture => 'Kamera: Bild kopieren';

  @override
  String get profilingStepDisplay => 'Kamera: in die Videotextur kopieren';

  @override
  String get profilingStepReadBack => 'Modell: Bild als Bildpunkte zurücklesen';

  @override
  String get profilingStepPreprocess => 'Modell: Eingabe vorbereiten';

  @override
  String get profilingStepModel => 'Modell: rechnen';

  @override
  String get profilingStepPostprocess => 'Modell: Ausgabe auswerten';

  @override
  String get profilingStepPublish => 'Kamera: Ergebnis verteilen';

  @override
  String get profilingLatency => 'Bildkopie bis App, Median';

  @override
  String get profilingPipeline => 'Ein Kamerabild auf dem Weg in die App';

  @override
  String profilingPipelineHint(int frames, String time) {
    final intl.NumberFormat framesNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String framesString = framesNumberFormat.format(frames);

    String _temp0 = intl.Intl.pluralLogic(
      frames,
      locale: localeName,
      other: 'Ein typisches von $framesString Bildern',
      one: 'Das einzige Bild',
    );
    return '$_temp0: $time von der ersten Kopie bis in die App. Jeder Balken beginnt, wo der darüber endet. Alles vor dieser Kopie fehlt: Kamera, Treiber und Umwandlung.';
  }

  @override
  String profilingSkipped(int skipped, int captured) {
    final intl.NumberFormat skippedNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String skippedString = skippedNumberFormat.format(skipped);
    final intl.NumberFormat capturedNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String capturedString = capturedNumberFormat.format(captured);

    return '$skippedString von $capturedString Kamerabildern ließ das Modell aus, weil es noch rechnete.';
  }

  @override
  String get profilingPartCapture => 'Bild kopieren';

  @override
  String get profilingPartTexture => 'In die Videotextur kopieren';

  @override
  String get profilingPartWaiting => 'Bis das Modell damit anfängt';

  @override
  String get profilingPartReadBack => 'Als Bildpunkte zurücklesen';

  @override
  String get profilingPartPreprocess => 'Eingabe vorbereiten';

  @override
  String get profilingPartModel => 'Modell rechnen';

  @override
  String get profilingPartPostprocess => 'Ausgabe auswerten';

  @override
  String get profilingPartDelivery => 'An die App übergeben';

  @override
  String get profilingAppCpu => 'Prozessor, diese App, Mittel aller Kerne';

  @override
  String get profilingCard => 'Grafikkarte, alle Programme, Mittel';

  @override
  String get profilingThreads => 'Welche Threads der App rechnen';

  @override
  String get profilingThreadsHint =>
      'In Prozent eines Prozessorkerns, über die ganze Aufzeichnung. Den Namen vergibt der Code, der den Thread startet; Linux behält davon 15 Zeichen.';

  @override
  String profilingThreadsOf(String name, int threads) {
    return '$name ($threads Threads)';
  }

  @override
  String profilingThreadDetail(String time, int threads) {
    String _temp0 = intl.Intl.pluralLogic(
      threads,
      locale: localeName,
      other: '$threads Threads',
      one: 'einem Thread',
    );
    return '$time Rechenzeit in $_temp0';
  }

  @override
  String get profilingUnnamedThreads => 'Ohne Namen';

  @override
  String get profilingOtherThreads => 'Alle übrigen';

  @override
  String get profilingLoad => 'Auslastung, in Prozent des ganzen Rechners';

  @override
  String get profilingLoadApp => 'Prozessor, diese App';

  @override
  String get profilingLoadMachine => 'Prozessor, alle Programme';

  @override
  String get profilingLoadCard => 'Grafikkarte, alle Programme';

  @override
  String get profilingMemory => 'Speicher';

  @override
  String get profilingMemoryApp => 'Diese App';

  @override
  String get profilingMemoryCard => 'Grafikkarte, alle Programme';

  @override
  String get profilingOperators => 'Im Inneren des Erkennungsmodells';

  @override
  String get profilingOperatorsHint =>
      'Misst jede Art von Rechenoperation im Erkennungsmodell auf einem leeren Bild, in bis zu 20 Läufen nach drei Aufwärmläufen. Es gelten Modell und Gerät, die unter Kamera: Live eingestellt sind. Eine laufende Kamera verlängert die Zeiten; schalte sie vorher aus, wo das geht.';

  @override
  String get profilingOperatorsMeasure => 'Messen';

  @override
  String get profilingOperatorsMeasuring => 'Misst';

  @override
  String get profilingOperatorsBusy => 'Stoppe zuerst die Aufzeichnung.';

  @override
  String profilingOperatorsFailed(String message) {
    return 'Das Modell ließ sich nicht messen: $message';
  }

  @override
  String profilingOperatorsRun(
    String model,
    String provider,
    String time,
    int runs,
  ) {
    String _temp0 = intl.Intl.pluralLogic(
      runs,
      locale: localeName,
      other: '$runs Läufe',
      one: 'einen Lauf',
    );
    return '$model auf $provider: $time je Lauf, im Mittel über $_temp0.';
  }

  @override
  String get profilingOperatorsCard =>
      'Die Zeit je Lauf enthält das Warten auf die Grafikkarte. Die Balken der Karte zeigen nur, wie lange die Übergabe dauert. Das Warten steckt im Zurückkopieren oder zwischen den Operationen.';

  @override
  String get profilingOperatorsCpu =>
      'Was mit (CPU) endet, rechnet der Prozessor selbst.';

  @override
  String profilingOperatorDetail(String percent, int calls) {
    String _temp0 = intl.Intl.pluralLogic(
      calls,
      locale: localeName,
      other: '$calls Aufrufe',
      one: 'ein Aufruf',
    );
    return '$percent % des Laufs, $_temp0';
  }

  @override
  String get profilingOtherOperators => 'Alle übrigen Arten';

  @override
  String get profilingBetweenOperators => 'Zwischen den Operationen';

  @override
  String get profilingBetweenOperatorsDetail =>
      'Was ONNX Runtime drumherum tut';

  @override
  String get profilingBetweenOperatorsCard =>
      'Was ONNX Runtime drumherum tut, hier auch das Warten auf die Karte';

  @override
  String get profilingNodes => 'Die längsten einzelnen Aufrufe';

  @override
  String appVersion(String version) {
    return 'Version $version';
  }

  @override
  String appNewVersion(String version) {
    return 'Version $version ist da';
  }

  @override
  String get appCheckForVersions => 'Nach neuen Versionen sehen';

  @override
  String get appCheckForVersionsHint =>
      'Fragt GitHub, wenn Sie diese Seite öffnen. GitHub sieht dabei Ihre IP-Adresse, wie bei jedem Seitenaufruf.';

  @override
  String get cameraPreparingModel =>
      'Das Modell wird vorbereitet. Der erste Start auf einer Grafikkarte kann einige Minuten dauern.';

  @override
  String get startBroken =>
      'OmniAccelerANT kann nicht starten: Ein Teil des Programms fehlt oder ist beschädigt.';

  @override
  String get startInstallAgain => 'Installiere die App bitte noch einmal.';

  @override
  String get startCopyDetails => 'Technische Details kopieren';

  @override
  String get errorReport => 'Fehlerbericht';

  @override
  String get errorReportHint =>
      'Geht etwas schief, notiert die App Uhrzeit, Version, System und die Stelle im Programm. Fragen, Antworten, Dateinamen und Schlüssel stehen nie darin. Der Bericht bleibt auf diesem Gerät.';

  @override
  String get errorReportEmpty => 'Bisher keine Fehler.';

  @override
  String get errorReportCopy => 'Kopieren';

  @override
  String get errorReportDelete => 'Löschen';
}
