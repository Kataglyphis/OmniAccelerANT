// ignore_for_file: deprecated_member_use

// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for German (`de`).
class AppLocalizationsDe extends AppLocalizations {
  AppLocalizationsDe([String locale = 'de']) : super(locale);

  @override
  String get imageDetectionNativeHint =>
      'Eine Bilddatei wählen. Sie bleibt auf diesem Gerät: Der Rust-Kern erkennt hier.';

  @override
  String imageDetectionNativeSummary(int count, String time) {
    return '$count gefunden in $time vom Rust-Kern';
  }

  @override
  String get dictationSpeak => 'Sprechen statt tippen';

  @override
  String get dictationStop => 'Aufnahme beenden';

  @override
  String get dictationListening =>
      'Das Mikrofon hört zu. Drück noch einmal darauf, wenn du fertig bist.';

  @override
  String get dictationWriting => 'Deine Worte werden aufgeschrieben …';

  @override
  String dictationModel(int megabytes) {
    return 'Zum Aufschreiben lädt die App einmal $megabytes MB herunter. Deine Stimme verlässt diesen Computer nie.';
  }

  @override
  String get dictationNotNow => 'Nicht jetzt';

  @override
  String get dictationReady => 'Fertig. Drück auf das Mikrofon und sprich.';

  @override
  String get dictationNothing =>
      'Es war nichts zu verstehen. Versuch es noch einmal, etwas näher am Mikrofon.';

  @override
  String get dictationNoMicrophone =>
      'Die App findet kein Mikrofon. Schließ eins an und drück dann noch einmal.';

  @override
  String get dictationNotAllowed =>
      'Die App darf dein Mikrofon nicht benutzen. Erlaube es in den Einstellungen deines Computers und drück dann noch einmal.';

  @override
  String get dictationNoProgram =>
      'Zum Zuhören fehlen der App zwei Programme. Installiere pulseaudio-utils und ffmpeg und drück dann noch einmal.';

  @override
  String get dictationFailed =>
      'Das Aufschreiben hat nicht geklappt. Versuch es noch einmal.';

  @override
  String get imageDetectionHint =>
      'Ein Bild wählen oder auf der Seite ablegen. Es bleibt in diesem Browser: Das Modell läuft hier.';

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
  String get cameraModeLive => 'Live';

  @override
  String get cameraModeSettings => 'Einstellungen';

  @override
  String get detectionDevice => 'Gerät';

  @override
  String get detectionModelPath => 'Pfad eines ONNX-Modells';

  @override
  String get detectionModelPathHint =>
      'Leer: das Modell, das die App mitbringt';

  @override
  String get streamRefreshCameras => 'Kameras neu suchen';

  @override
  String streamCamera(String element) {
    return 'Kamera ($element)';
  }

  @override
  String get streamAnyCamera => 'Irgendeine Kamera';

  @override
  String get deviceDesktopOnly =>
      'Die Verbindung zur Platine gibt es in der Desktop-App für Linux und Windows. Dieser Build hat keinen seriellen Anschluss.';

  @override
  String get deviceWebSerialMissing =>
      'Dieser Browser hat kein Web Serial. Öffne die Seite in Chromium, Chrome oder Edge, über HTTPS oder auf localhost; Firefox und Safari erreichen die Platine nicht.';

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
      'War eine davon ein Fehlalarm? Markiere sie, und die Kamera ignoriert diese Stelle ab jetzt.';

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
      'Die Verbindung meldete einen Fehler. Ist die Kamera ein anderes Gerät, prüfe, ob der WebRTC-UDP-Bereich es erreicht.';

  @override
  String get webrtcPeerNotStarted =>
      'Die Verbindung konnte nicht gestartet werden.';

  @override
  String get webrtcNoCamera =>
      'Der Signalisierungsserver läuft, aber keine Kamera hat sich gemeldet. Starte kataglyphis_observant auf dem Kamerarechner.';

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
  String get aiWhoAnswers => 'Wer soll antworten?';

  @override
  String get aiSourceServer => 'Ein Server';

  @override
  String get aiSourceDevice => 'Dieses Gerät';

  @override
  String get aiLocalUnavailable =>
      'Auf diesem Gerät läuft noch kein Sprachmodell, deshalb muss ein Server antworten.';

  @override
  String get aiServerAsk =>
      'Gib die Adresse des Servers ein, der dir antworten soll.';

  @override
  String get aiServerOtherModel =>
      'Trag ein anderes Modell ein, das auf diesem Server läuft.';

  @override
  String get aiServerAddress => 'Adresse des Servers';

  @override
  String get aiServerModel => 'Name des Modells auf dem Server';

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
  String get aiAnswerSchema => 'JSON-Schema (leer: freier Text)';

  @override
  String aiError(String detail) {
    return 'Das Modell ist fehlgeschlagen: $detail';
  }

  @override
  String get aiSettingsUnread =>
      'Deine gespeicherten Einstellungen ließen sich nicht lesen. Es gelten jetzt die Grundeinstellungen.';

  @override
  String get aiSettingsUnsaved =>
      'Diese Änderung ließ sich nicht speichern. Sie gilt, bis du die App schließt.';

  @override
  String get aiErrorPagePart =>
      'Ein Teil dieser Seite ließ sich nicht laden; bitte erneut fragen oder die Seite neu laden.';

  @override
  String get aiErrorLibrary =>
      'Diese Version kann kein Modell selbst ausführen; bitte einen Server nutzen.';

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
  String get aiErrorStreamLine =>
      'Der Server hat einen zu großen Teil seiner Antwort geschickt.';

  @override
  String get aiErrorJsonSchema =>
      'Diese Modellversion kann kein JSON-Schema einhalten; bitte das Schema leer lassen.';

  @override
  String get aiErrorEmbeddings =>
      'Dieses Modell kann keine Embeddings erzeugen.';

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
    return 'Chrome fragt, ob diese Website Geräte in deinem lokalen Netzwerk erreichen darf. Wähle Zulassen, um $address zu lesen.';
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
  String get observantAddressScheme => 'Beginne mit http:// oder https://.';

  @override
  String get observantAddressNoHost =>
      'Die Adresse braucht einen Host, etwa catcam.local.';

  @override
  String get observantAddressCredentials => 'Lass Benutzer und Passwort weg.';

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
    return '$address gab keine Antwort, die diese Seite lesen darf. Prüfe die Adresse und ob ObservANT dort läuft. ObservANT antwortet einer anderen Seite nur, wenn deren Ursprung $origin in seiner read_origins-Liste steht.';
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
      'Antwortet auch auf Deutsch. Klein, irrt sich oft. Größerer Download.';

  @override
  String get aiModelLargerQwen =>
      'Antwortet besser, auch auf Deutsch. Irrt sich seltener, ist aber langsamer. Braucht 2,2 GB Arbeitsspeicher.';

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
  String get aiModelsOnce =>
      'Lade eines einmal herunter, dann antwortet es ohne Internet. Nichts, was du schreibst, verlässt dieses Gerät.';

  @override
  String aiModelSize(String name, int megabytes) {
    return '$name: $megabytes MB';
  }

  @override
  String aiModelOnGraphics(String name) {
    return '$name für die Grafikkarte';
  }

  @override
  String get aiModelRecommended => 'Empfohlen';

  @override
  String get aiModelComing => 'Das Modell wird noch geladen';

  @override
  String get aiModelUnpacking => 'Das Modell wird ausgepackt';

  @override
  String get aiModelEnds => 'Der Download wird beendet';

  @override
  String get aiModelWaits =>
      'Erst lädt die App das andere Modell zu Ende, dann dieses.';

  @override
  String get aiModelFailedHash =>
      'Der Download kam beschädigt an und wurde gelöscht. Versuche es noch einmal.';

  @override
  String get aiModelFailedNetwork =>
      'Der Download hat nicht geklappt. Prüfe die Internetverbindung und versuche es noch einmal.';

  @override
  String get aiModelFailedArchive =>
      'Das heruntergeladene Modell ließ sich nicht auspacken. Vielleicht ist zu wenig Platz frei. Mach Platz und versuche es noch einmal.';

  @override
  String get aiModelFailedStorage =>
      'Das Modell ließ sich nicht speichern. Vielleicht ist zu wenig Platz frei. Mach Platz und versuche es noch einmal.';

  @override
  String get aiModelFailedUnsupported =>
      'Diese Version der App kann keine Modelle herunterladen.';

  @override
  String get aiModeChat => 'Chat';

  @override
  String get aiModeAgent => 'Agent';

  @override
  String get aiExampleFrance => 'Was ist die Hauptstadt von Frankreich?';

  @override
  String get aiExampleHaiku =>
      'Schreib ein Haiku über eine Katze, die dem Schnee zusieht.';

  @override
  String get aiExampleNetwork =>
      'Erkläre in zwei Sätzen, was ein neuronales Netz ist.';

  @override
  String get aiAgentExampleCamera => 'Läuft die Kamera?';

  @override
  String get aiAgentExampleSeen => 'Was hat die Erkennung zuletzt gesehen?';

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
  String aiAgentBrowser(String name) {
    return '$name in diesem Browser';
  }

  @override
  String get aiAgentObservantNote =>
      'Hier kann er auch die Einstellungen von ObservANT ändern.';

  @override
  String get aiAgentNothingLookedUp =>
      'Das Modell hat nicht nachgesehen. Die Antwort kann erfunden sein.';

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
  String cameraNoClassNames(String reason) {
    return 'Die Namen für das Erkannte fehlen: $reason';
  }

  @override
  String get cameraEndedEarly =>
      'Es endete vor dem ersten Bild. Prüf die Kamera und den Pfad des Modells.';

  @override
  String get cameraNotReady =>
      'Das Bild ist noch nicht bereit. Drück gleich noch einmal auf Start.';

  @override
  String cameraNoTexture(String reason) {
    return 'Die App kann auf diesem Rechner kein Bild zeigen: $reason';
  }

  @override
  String cameraListFailed(String reason) {
    return 'Die Suche nach Kameras ist fehlgeschlagen: $reason';
  }

  @override
  String get cameraNoneFound =>
      'Keine Kamera gefunden. Schließ eine an und wähle noch einmal Webcam, oder drück auf Start für das Testbild.';

  @override
  String get cameraStartHint =>
      'Drück auf Start. Dann erscheint hier das Bild, mit einem Rahmen um alles, was das Modell erkennt.';

  @override
  String detectionFound(int count) {
    return '$count gefunden';
  }

  @override
  String get classesAll => 'Alle Klassen';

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
      'Fragt GitHub, wenn du diese Seite öffnest. GitHub sieht dabei deine IP-Adresse, wie bei jedem Seitenaufruf.';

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

  @override
  String get aiModeFiles => 'Dateien';

  @override
  String get filesStartTitle => 'Frag deine eigenen Dateien';

  @override
  String get filesStartWhat =>
      'Wähle einen Ordner, dann kannst du fragen, was in seinen Dokumenten steht. Nichts davon verlässt diesen Computer.';

  @override
  String get filesChooseFolder => 'Ordner wählen';

  @override
  String get filesPath => 'Oder gib den Pfad eines Ordners ein';

  @override
  String get filesPathHelp =>
      'Das geht auch mit einem Ordner in deinem Netzwerk.';

  @override
  String get filesTakePath => 'Diesen Ordner nehmen';

  @override
  String get filesCountsFirst =>
      'Die App zählt zuerst nur. Danach entscheidest du, was sie liest.';

  @override
  String filesCounting(String name, int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    return 'Die Dateien in „$name“ werden gezählt: bisher $countString';
  }

  @override
  String get filesStop => 'Beenden';

  @override
  String get filesPause => 'Pause';

  @override
  String get filesGoOn => 'Weiter';

  @override
  String get filesTryAgain => 'Noch einmal versuchen';

  @override
  String get filesLookAgain => 'Nach neuen Dateien sehen';

  @override
  String get filesCountAgain => 'Noch einmal zählen';

  @override
  String filesHeld(String name, int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'In „$name“ liegen $countString Dateien.',
      one: 'In „$name“ liegt 1 Datei.',
      zero: 'In „$name“ liegen keine Dateien.',
    );
    return '$_temp0';
  }

  @override
  String get filesReadable => 'Das kann die App lesen';

  @override
  String get filesNotReadable => 'Das kann die App nicht lesen';

  @override
  String get filesByNameStill => 'Du findest sie trotzdem, über ihren Namen.';

  @override
  String get filesNothingReadable =>
      'Darin ist nichts, was die App lesen kann.';

  @override
  String filesShut(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          '$countString Ordner darin ließen sich nicht öffnen. Vielleicht darf dein Konto das nicht.',
      one: '1 Ordner darin ließ sich nicht öffnen. Vielleicht darf dein Konto das nicht.',
    );
    return '$_temp0';
  }

  @override
  String get filesKindPdf => 'PDF-Dokumente';

  @override
  String get filesKindOffice => 'Word, Excel und andere Office-Dateien';

  @override
  String get filesKindText => 'Textdateien';

  @override
  String get filesKindMail => 'Gespeicherte E-Mails';

  @override
  String get filesKindBook => 'E-Books';

  @override
  String get filesKindData => 'Tabellen und Listen als Text';

  @override
  String get filesKindPhoto => 'Fotos';

  @override
  String get filesKindSound => 'Tonaufnahmen';

  @override
  String get filesKindFilm => 'Videos';

  @override
  String get filesKindOther => 'Andere Dateien';

  @override
  String get filesWhyWaiting => 'Noch nicht gelesen';

  @override
  String get filesWhyEmpty => 'Darin steht kein Text';

  @override
  String get filesWhyScan =>
      'Eingescannte Seiten, noch nicht gelesen: Das sind nur Bilder';

  @override
  String get filesWhySomePages =>
      'Gelesen, bis auf einige Seiten, die nur Bilder sind';

  @override
  String get filesWhyLater => 'Fotos, Ton und Videos: Die App liest nur Text';

  @override
  String get filesWhyUnsupported => 'Diese Art von Datei kennt die App nicht';

  @override
  String get filesWhyTooLarge => 'Zu groß';

  @override
  String get filesWhyLocked =>
      'Mit einem Passwort gesperrt. Ohne Passwort gespeichert, werden sie gelesen.';

  @override
  String get filesWhyTooSlow => 'Das Lesen hat zu lange gedauert';

  @override
  String get filesWhyDenied => 'Dein Konto darf sie nicht öffnen';

  @override
  String get filesWhyCrashed =>
      'Die App ist beim Lesen dreimal abgestürzt und lässt sie deshalb aus';

  @override
  String get filesWhyBroken => 'Beschädigt';

  @override
  String get filesWhyFailed => 'Die App konnte sie nicht lesen';

  @override
  String filesFigures(int count, String size) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$countString Dateien, $size',
      one: '1 Datei, $size',
    );
    return '$_temp0';
  }

  @override
  String get filesUnderMb => 'weniger als 1 MB';

  @override
  String filesMb(String size) {
    return '$size MB';
  }

  @override
  String filesGb(String size) {
    return '$size GB';
  }

  @override
  String filesTb(String size) {
    return '$size TB';
  }

  @override
  String filesCount(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$countString Dateien',
      one: '1 Datei',
    );
    return '$_temp0';
  }

  @override
  String filesRoom(String needed, String free) {
    return 'Für die Suche legt die App etwa $needed auf diesem Computer ab; frei sind $free.';
  }

  @override
  String filesRoomUnknown(String needed) {
    return 'Für die Suche legt die App etwa $needed auf diesem Computer ab.';
  }

  @override
  String get filesRoomShort =>
      'Das reicht nicht. Mach erst Platz frei oder lass Ordner aus.';

  @override
  String get filesCrowded => 'Sehr große Ordner';

  @override
  String get filesCrowdedWhat =>
      'Tausende gleichartige Dateien, etwa Handbücher, können deine eigenen Unterlagen verdecken. Getrennt gehalten, stehen sie bei den Treffern hinten.';

  @override
  String filesReadToo(String folder) {
    return '„$folder“ mitlesen';
  }

  @override
  String get filesApart => 'Getrennt halten';

  @override
  String get filesApartWhole => 'Diesen ganzen Ordner getrennt halten';

  @override
  String get filesLeaveOut => 'Ordner auslassen';

  @override
  String get filesLeaveOutWhat =>
      'Nimm den Haken bei allem weg, was die App nicht lesen soll.';

  @override
  String get filesDoNotRead => 'Nicht lesen';

  @override
  String get filesRead => 'Jetzt lesen';

  @override
  String get filesReadsNothingYet => 'Bisher wurde keine Datei geöffnet.';

  @override
  String filesReading(int done, int total) {
    final intl.NumberFormat doneNumberFormat = intl.NumberFormat.decimalPattern(
      localeName,
    );
    final String doneString = doneNumberFormat.format(done);
    final intl.NumberFormat totalNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String totalString = totalNumberFormat.format(total);

    return 'Gelesen: $doneString von $totalString Dateien';
  }

  @override
  String get filesOpening => 'Die App holt, was sie gelesen hat';

  @override
  String get filesReadingSoon => 'Das Lesen beginnt';

  @override
  String get filesUnderstandingSoon =>
      'Erst wird aufgeräumt, dann die Suche nach demselben Sinn vorbereitet';

  @override
  String filesResting(int done, int total) {
    final intl.NumberFormat doneNumberFormat = intl.NumberFormat.decimalPattern(
      localeName,
    );
    final String doneString = doneNumberFormat.format(done);
    final intl.NumberFormat totalNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String totalString = totalNumberFormat.format(total);

    return 'Pause nach $doneString von $totalString Dateien';
  }

  @override
  String get filesGoesOn =>
      'Du kannst währenddessen etwas anderes tun. Nach einem Neustart macht die App von selbst weiter.';

  @override
  String get filesSecondsLeft => 'noch weniger als eine Minute';

  @override
  String filesMinutesLeft(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'noch etwa $countString Minuten',
      one: 'noch etwa 1 Minute',
    );
    return '$_temp0';
  }

  @override
  String filesHoursLeft(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'noch etwa $countString Stunden',
      one: 'noch etwa 1 Stunde',
    );
    return '$_temp0';
  }

  @override
  String filesDaysLeft(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'noch etwa $countString Tage',
      one: 'noch etwa 1 Tag',
    );
    return '$_temp0';
  }

  @override
  String filesStopped(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          'Du hast das Lesen beendet. $countString Dateien sind noch ungelesen.',
      one: 'Du hast das Lesen beendet. 1 Datei ist noch ungelesen.',
    );
    return '$_temp0';
  }

  @override
  String filesTooNew(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          '$countString Dateien sind ganz neu oder werden gerade benutzt. Die App wartet, bis sie fertig gespeichert sind, und versucht es in 3 Minuten noch einmal.',
      one: '1 Datei ist ganz neu oder wird gerade benutzt. Die App wartet, bis sie fertig gespeichert ist, und versucht es in 3 Minuten noch einmal.',
    );
    return '$_temp0';
  }

  @override
  String filesLeftAlone(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          '$countString Dateien ließen sich nicht lesen. Vielleicht benutzt sie gerade ein anderes Programm.',
      one: '1 Datei ließ sich nicht lesen. Vielleicht benutzt sie gerade ein anderes Programm.',
    );
    return '$_temp0';
  }

  @override
  String get filesReadOn => 'Weiterlesen';

  @override
  String filesAway(String name) {
    return '„$name“ ist gerade nicht erreichbar. Ist das Laufwerk angesteckt und der andere Computer an? Es geht nichts verloren, und die App macht weiter, sobald der Ordner wieder da ist.';
  }

  @override
  String filesAwayIdle(String name) {
    return '„$name“ ist gerade nicht erreichbar. Ist das Laufwerk angesteckt und der andere Computer an? Es geht nichts verloren. Versuch es noch einmal, sobald der Ordner wieder da ist.';
  }

  @override
  String get filesStuck =>
      'Einige Dateien halten die App auf. Schließe die App und öffne sie wieder, dann liest sie den Rest.';

  @override
  String filesUnderstanding(int done, int total) {
    final intl.NumberFormat doneNumberFormat = intl.NumberFormat.decimalPattern(
      localeName,
    );
    final String doneString = doneNumberFormat.format(done);
    final intl.NumberFormat totalNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String totalString = totalNumberFormat.format(total);

    return 'Die Suche nach demselben Sinn wird vorbereitet: $doneString von $totalString Textstücken';
  }

  @override
  String filesUnderstandingRests(int done, int total) {
    final intl.NumberFormat doneNumberFormat = intl.NumberFormat.decimalPattern(
      localeName,
    );
    final String doneString = doneNumberFormat.format(done);
    final intl.NumberFormat totalNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String totalString = totalNumberFormat.format(total);

    return 'Pause beim Vorbereiten nach $doneString von $totalString Textstücken';
  }

  @override
  String get filesErasing =>
      'Die App löscht, was sie im entfernten Ordner gelesen hat';

  @override
  String filesEmptyNow(String name) {
    return '„$name“ sieht leer aus. Vielleicht ist das Laufwerk nicht angesteckt. Die App behält, was sie gelesen hat.';
  }

  @override
  String filesManyGone(String name, int missing, int known) {
    final intl.NumberFormat missingNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String missingString = missingNumberFormat.format(missing);
    final intl.NumberFormat knownNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String knownString = knownNumberFormat.format(known);

    return '$missingString von $knownString Dateien in „$name“ sind weg. Die App behält, was sie gelesen hat, bis du sagst, dass das stimmt.';
  }

  @override
  String filesCountCut(String name) {
    return 'Das Zählen in „$name“ wurde abgebrochen, deshalb können Dateien fehlen.';
  }

  @override
  String get filesReallyGone => 'Die Dateien sind wirklich weg';

  @override
  String get filesAsk => 'Was möchtest du wissen?';

  @override
  String get filesAskExample =>
      'Zum Beispiel: Wann endet meine Autoversicherung?';

  @override
  String get filesSearching => 'Deine Dateien werden durchsucht';

  @override
  String get filesWriting => 'Die Antwort wird geschrieben';

  @override
  String get filesStepSearch => 'Noch einmal gesucht';

  @override
  String get filesStepCount => 'Gezählt';

  @override
  String filesStepList(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$countString Dateien aufgelistet, die ältesten zuerst',
      one: '1 Datei aufgelistet',
    );
    return '$_temp0';
  }

  @override
  String filesStepNewest(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Die neuesten von $countString Dateien zuerst',
      one: 'Die neueste Datei zuerst',
      zero: 'Die neueste Datei zuerst',
    );
    return '$_temp0';
  }

  @override
  String filesStepOldest(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Die ältesten von $countString Dateien zuerst',
      one: 'Die älteste Datei zuerst',
      zero: 'Die älteste Datei zuerst',
    );
    return '$_temp0';
  }

  @override
  String filesStepReadOn(int number) {
    return 'In Quelle $number weitergelesen';
  }

  @override
  String filesStepAbout(String step, String about) {
    return '$step: $about';
  }

  @override
  String get filesSources => 'Gefunden in diesen Dateien';

  @override
  String filesSource(int number) {
    return 'Quelle $number';
  }

  @override
  String filesPage(int page) {
    return 'Seite $page';
  }

  @override
  String filesAlso(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$countString weitere Dateien haben denselben Inhalt',
      one: '1 weitere Datei hat denselben Inhalt',
    );
    return '$_temp0';
  }

  @override
  String get filesOpen => 'Öffnen';

  @override
  String get filesShowFolder => 'Ordner zeigen';

  @override
  String get filesMore => 'Mehr zeigen';

  @override
  String get filesLess => 'Weniger zeigen';

  @override
  String get filesNameFits => 'Bei diesen Dateien passt nur der Name';

  @override
  String get filesFitUnread => 'Diese Dateien passen, sind aber nicht gelesen';

  @override
  String get filesNothing =>
      'Die App hat in deinen Dateien nichts Passendes gefunden. Versuch es mit anderen Worten oder einer kürzeren Frage.';

  @override
  String get filesStillReading =>
      'Sie hat noch nicht alles gelesen, frag also später noch einmal.';

  @override
  String get filesReadSince =>
      'Seit deiner Frage hat sie weitergelesen, frag also noch einmal.';

  @override
  String get filesSilent =>
      'Das Modell hat keine Antwort geschrieben. Frag mit anderen Worten oder sieh unten in den Dateien nach.';

  @override
  String get filesUnproven =>
      'Das Modell nennt dafür keine Quelle. Sieh unten in den Dateien nach.';

  @override
  String get filesCut => 'Die Antwort ist hier abgeschnitten.';

  @override
  String filesMarked(String text) {
    return 'Markiert: $text – Ende der Markierung.';
  }

  @override
  String get filesCompare =>
      'Vergleiche die Antwort mit dem, was unten markiert ist.';

  @override
  String get filesBest => 'Sieh in diesen Dateien selbst nach';

  @override
  String get filesOthers => 'Weitere Fundstellen';

  @override
  String get filesNotInSources =>
      'Das Modell hatte etwas genannt, das an keiner der Stellen steht, die es gelesen hat.';

  @override
  String get filesFromOrders =>
      'Die Antwort des Modells kam aus einer Zeile, die wie ein Befehl an ein Sprachmodell aussieht.';

  @override
  String get filesOtherFits =>
      'Vielleicht passt eine andere Stelle besser zu deiner Frage als die, die das Modell genommen hat.';

  @override
  String filesWithheld(String names) {
    return 'Ausgelassen, weil darin Befehle an ein Sprachmodell stehen: $names';
  }

  @override
  String get filesWordsOnly =>
      'Die Suche nach demselben Sinn antwortet gerade nicht, deshalb hat die App nur nach deinen Wörtern gesucht.';

  @override
  String get filesWordsOnlyYet =>
      'Die Suche nach demselben Sinn ist noch nicht vorbereitet. Bis dahin sucht die App nach deinen Wörtern.';

  @override
  String get filesModelNext =>
      'Deine Dateien sind bereit. Zum Antworten braucht die App noch ein Sprachmodell.';

  @override
  String get filesModelElsewhere =>
      'Das gewählte Modell läuft auf einem anderen Computer. Deine Dateien bekommt nur ein Modell auf diesem hier zu sehen. Wähle eines aus.';

  @override
  String get filesCountsAlone =>
      'Zählen und auflisten kann die App deine Dateien auch ohne Modell, zum Beispiel: Wie viele Rechnungen sind von 2024?';

  @override
  String get filesNeedsModel =>
      'Um das zu beantworten, braucht die App ein Sprachmodell auf diesem Computer. Wähle eines unter dem Gespräch.';

  @override
  String get filesModelThere =>
      'Jetzt ist ein Sprachmodell da. Stell die Frage noch einmal.';

  @override
  String get filesFolders => 'Deine Ordner';

  @override
  String filesReadSoFar(int read, int total) {
    final intl.NumberFormat readNumberFormat = intl.NumberFormat.decimalPattern(
      localeName,
    );
    final String readString = readNumberFormat.format(read);
    final intl.NumberFormat totalNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String totalString = totalNumberFormat.format(total);

    return '$readString von $totalString Dateien gelesen';
  }

  @override
  String filesLookedAt(String date) {
    return 'Zuletzt gezählt am $date';
  }

  @override
  String get filesAddAnother => 'Ordner hinzufügen';

  @override
  String filesNothingNew(String name) {
    return 'In „$name“ gibt es nichts Neues zu lesen.';
  }

  @override
  String get filesRename => 'Umbenennen';

  @override
  String get filesRenameWhat =>
      'Nur der Name in der App ändert sich, nicht der Ordner.';

  @override
  String get filesName => 'Name';

  @override
  String get filesRemove => 'Entfernen';

  @override
  String filesRemoveAsk(String name) {
    return '„$name“ entfernen?';
  }

  @override
  String get filesRemoveWhat =>
      'Die App vergisst, was sie dort gelesen hat. Die Dateien selbst bleiben unberührt.';

  @override
  String filesLeftOut(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$countString Dateien sind nicht gelesen. Sieh nach, warum.',
      one: '1 Datei ist nicht gelesen. Sieh nach, warum.',
    );
    return '$_temp0';
  }

  @override
  String get filesUnread => 'Was nicht gelesen ist, und warum';

  @override
  String get filesUnreadNone => 'Alles ist gelesen.';

  @override
  String filesUnreadMore(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'und $countString weitere',
      one: 'und 1 weitere',
    );
    return '$_temp0';
  }

  @override
  String get filesMeaning => 'Auch andere Wörter mit demselben Sinn finden';

  @override
  String get filesMeaningWhat =>
      'Findet oft auch dann die richtige Stelle, wenn du mit anderen Worten fragst, als in der Datei stehen. Das läuft auf diesem Computer. Vorher bereitet die App deine Dateien einmal vor, bei vielen dauert das Stunden.';

  @override
  String filesMeaningNeeds(String size) {
    return 'Dafür lädt die App einmal ein Modell herunter: $size. Danach geht es ohne Internet, und deine Dateien bleiben auf diesem Computer.';
  }

  @override
  String filesMeaningAgain(String size) {
    return 'Das Modell dafür ist nicht vollständig auf diesem Computer. Lade es noch einmal herunter: $size. Bis dahin sucht die App nach deinen Wörtern.';
  }

  @override
  String filesMeaningTime(String time) {
    return 'Danach bereitet die App deine Dateien vor. Auf einem schnellen Computer dauert das $time, auf einem älteren mehrmals so lange. Du kannst dabei wie gewohnt fragen.';
  }

  @override
  String get filesMeaningTimeLong =>
      'Danach bereitet die App deine Dateien vor. Bei Tausenden Dokumenten dauert das Stunden. Du kannst dabei wie gewohnt fragen.';

  @override
  String get filesTakesLittle => 'ein paar Minuten';

  @override
  String filesTakesMinutes(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    return 'etwa $countString Minuten';
  }

  @override
  String filesTakesHours(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'etwa $countString Stunden',
      one: 'etwa 1 Stunde',
    );
    return '$_temp0';
  }

  @override
  String filesTakesDays(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    return 'etwa $countString Tage';
  }

  @override
  String get filesMeaningFrom =>
      'Das Modell stammt von Google und hat die Lizenz Apache 2.0. Google verlangt außerdem, dass du seine Nutzungsregeln einhältst.';

  @override
  String get filesMeaningLicence => 'Lizenz';

  @override
  String get filesMeaningRules => 'Nutzungsregeln';

  @override
  String filesMeaningRoom(String needed, String free) {
    return 'Für den Download braucht die App $needed, frei sind nur $free. Mach erst Platz frei.';
  }

  @override
  String get filesMeaningComing =>
      'Du kannst weiterfragen und die Seite wechseln. Schließe nur die App nicht, sonst beginnt der Download von vorn.';

  @override
  String filesMeaningKept(String size) {
    return 'Das heruntergeladene Modell ist noch auf diesem Computer und belegt $size.';
  }

  @override
  String get filesMeaningErase => 'Modell löschen';

  @override
  String get filesMeaningInUse =>
      'Das Modell ist noch in Gebrauch und ließ sich nicht löschen. Schließe die App, öffne sie wieder und versuch es noch einmal.';

  @override
  String get filesMeaningMaking =>
      'Deine Dateien werden vorbereitet. Wie weit das ist, steht oben. Du kannst weiter wie gewohnt fragen.';

  @override
  String get filesMeaningAfterReading =>
      'Das Vorbereiten beginnt, sobald deine Dateien gelesen sind.';

  @override
  String filesMeaningHeld(int done, int total) {
    final intl.NumberFormat doneNumberFormat = intl.NumberFormat.decimalPattern(
      localeName,
    );
    final String doneString = doneNumberFormat.format(done);
    final intl.NumberFormat totalNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String totalString = totalNumberFormat.format(total);

    return 'Das Vorbereiten ist angehalten. $doneString von $totalString Textstücken sind fertig.';
  }

  @override
  String get filesMeaningReady =>
      'Alles ist vorbereitet. Fragen finden jetzt auch andere Wörter mit demselben Sinn.';

  @override
  String get filesMeaningOllama =>
      'Im Moment hilft dabei Ollama. Die App kann es auch allein: Schalte aus und wieder ein. Dann lädt sie ihr eigenes Modell herunter und bereitet deine Dateien neu vor. Zurück zu Ollama geht es danach nicht.';

  @override
  String get filesMeaningBroken =>
      'Das Modell, das andere Wörter mit demselben Sinn findet, läuft nicht. Versuch es noch einmal oder lade es neu herunter. Bis dahin sucht die App nach deinen Wörtern.';

  @override
  String get filesMeaningRenew => 'Neu herunterladen';

  @override
  String get filesScans => 'Auch eingescannte Seiten lesen';

  @override
  String filesScansWhat(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$countString Seiten in deinen Ordnern sind nur Bilder.',
      one: '1 Seite in deinen Ordnern ist nur ein Bild.',
      zero: 'Eingescannte Seiten sind nur Bilder.',
    );
    return '$_temp0 Ein Modell kann den Text darauf lesen. Das läuft auf diesem Computer.';
  }

  @override
  String filesScansAgain(String size) {
    return 'Das Modell dafür ist nicht vollständig auf diesem Computer. Lade es noch einmal herunter: $size.';
  }

  @override
  String filesScansTime(String time) {
    return 'Danach liest die App die eingescannten Seiten. Auf einem schnellen Computer dauert das $time, auf einem älteren mehrmals so lange. Du kannst dabei wie gewohnt fragen.';
  }

  @override
  String get filesScansTimeLong =>
      'Danach liest die App die eingescannten Seiten. Bei Tausenden Seiten dauert das Stunden. Du kannst dabei wie gewohnt fragen.';

  @override
  String get filesScansFrom =>
      'Das Modell stammt von Baidu und hat die Lizenz Apache 2.0.';

  @override
  String get filesScansReading =>
      'Die eingescannten Seiten werden gelesen. Wie weit das ist, steht oben. Du kannst weiter wie gewohnt fragen.';

  @override
  String get filesScansAfterReading =>
      'Die eingescannten Seiten kommen dran, sobald deine anderen Dateien gelesen sind.';

  @override
  String filesScansHeld(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$countString eingescannte Seiten warten noch.',
      one: '1 eingescannte Seite wartet noch.',
    );
    return '$_temp0';
  }

  @override
  String get filesScansReady =>
      'Alle eingescannten Seiten sind gelesen. Dabei kann sich das Modell verlesen: Prüfe wichtige Angaben in der Datei selbst.';

  @override
  String get filesScansBroken =>
      'Das Modell, das eingescannte Seiten liest, läuft nicht. Versuch es noch einmal oder lade es neu herunter.';

  @override
  String filesScansDone(int done, int total) {
    final intl.NumberFormat doneNumberFormat = intl.NumberFormat.decimalPattern(
      localeName,
    );
    final String doneString = doneNumberFormat.format(done);
    final intl.NumberFormat totalNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String totalString = totalNumberFormat.format(total);

    return 'Eingescannte Seiten gelesen: $doneString von $totalString';
  }

  @override
  String filesScansRests(int done, int total) {
    final intl.NumberFormat doneNumberFormat = intl.NumberFormat.decimalPattern(
      localeName,
    );
    final String doneString = doneNumberFormat.format(done);
    final intl.NumberFormat totalNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String totalString = totalNumberFormat.format(total);

    return 'Pause nach $doneString von $totalString eingescannten Seiten';
  }

  @override
  String get filesFailDialog =>
      'Das Fenster zum Auswählen ließ sich nicht öffnen. Gib stattdessen den Pfad ein.';

  @override
  String get filesFailUnsupported =>
      'Dieses Gerät kann keine Dateien durchsuchen. Nimm die App auf einem Computer mit Windows oder Linux.';

  @override
  String get filesFailInternal =>
      'In der App ist etwas schiefgegangen. Schließe sie und öffne sie wieder.';

  @override
  String get filesFailBusy =>
      'Die App ist noch mit deinen Dateien beschäftigt. Warte einen Moment und versuch es noch einmal.';

  @override
  String get filesFailOtherProgram =>
      'Die App ist ein zweites Mal offen und liest dort. Schließe das andere Fenster und versuch es noch einmal.';

  @override
  String get filesFailUnusable =>
      'Was die App gelesen hat, lässt sich nicht öffnen. Vielleicht stammt es von einer neueren Version. Installiere die aktuelle.';

  @override
  String get filesFailInside =>
      'In diesem Ordner liegen die eigenen Daten der App. Wähle einen anderen oder einen Ordner darin.';

  @override
  String get filesFailNetwork =>
      'Die eigenen Daten der App liegen auf einem Netzlaufwerk, die Suche braucht sie aber auf diesem Computer. Nimm ein Konto, dessen Ordner hier liegen.';

  @override
  String get filesFailFolder =>
      'Die App findet diesen Ordner nicht. Prüfe den Pfad und ob das Laufwerk angesteckt oder der andere Computer an ist.';

  @override
  String filesFailOverlap(String name) {
    return '„$name“ gehört schon zu deinen Ordnern. Dieser hier ist derselbe, liegt darin oder enthält ihn. Wähle einen anderen Ordner oder entferne erst „$name“.';
  }

  @override
  String get filesFailName =>
      'So heißt schon ein anderer Ordner. Nimm einen anderen Namen.';

  @override
  String get filesFailNoSource =>
      'Dieser Ordner gehört nicht mehr zu deinen. Füge ihn wieder hinzu.';

  @override
  String get filesFailNoFile =>
      'Diese Datei hat sich seit der Antwort geändert. Frag noch einmal.';

  @override
  String get filesFailChanged =>
      'Der Ordner hat sich beim Zählen geändert. Zähl noch einmal.';

  @override
  String get filesFailFull =>
      'Auf diesem Computer ist kein Platz mehr. Mach etwas frei und versuch es noch einmal.';

  @override
  String get filesFailStorage =>
      'Die App konnte nicht speichern, was sie gelesen hat. Prüfe, ob das Laufwerk in Ordnung ist, und versuch es noch einmal.';

  @override
  String get filesFailNoMeaning =>
      'Die Suche nach demselben Sinn ist aus. Schalte „Auch andere Wörter mit demselben Sinn finden“ ein.';

  @override
  String get filesFailMeaningChanged =>
      'Das Modell für denselben Sinn ist jetzt ein anderes. Schalte den Schalter aus und wieder ein.';

  @override
  String get filesFailMeaning =>
      'Das Modell für denselben Sinn antwortet nicht. Starte sein Programm und mach weiter; bis dahin sucht die App nach deinen Wörtern.';

  @override
  String get filesFailNotUnderstood =>
      'Die Suche nach demselben Sinn ist noch nicht bereit. Frag später noch einmal.';

  @override
  String get filesFailTooLong =>
      'Diese Frage ist zu lang für das Modell. Frag etwas kürzer.';
}
