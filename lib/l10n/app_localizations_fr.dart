// ignore_for_file: deprecated_member_use

// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for French (`fr`).
class AppLocalizationsFr extends AppLocalizations {
  AppLocalizationsFr([String locale = 'fr']) : super(locale);

  @override
  String get imageDetectionNativeHint =>
      'Choisissez un fichier image. Il reste sur cet appareil : le cœur Rust détecte ici même.';

  @override
  String imageDetectionNativeSummary(int count, String time) {
    return '$count trouvés en $time par le cœur Rust';
  }

  @override
  String get dictationSpeak => 'Parler au lieu d\'écrire';

  @override
  String get dictationStop => 'Arrêter l\'écoute';

  @override
  String get dictationListening =>
      'Le micro vous écoute. Appuyez de nouveau dessus quand vous avez fini.';

  @override
  String get dictationWriting => 'Transcription de vos paroles…';

  @override
  String dictationModel(int megabytes) {
    return 'Pour transcrire vos paroles, l\'application télécharge $megabytes Mo une seule fois. Votre voix ne quitte jamais cet ordinateur.';
  }

  @override
  String get dictationNotNow => 'Pas maintenant';

  @override
  String get dictationReady => 'C\'est prêt. Appuyez sur le micro et parlez.';

  @override
  String get dictationNothing =>
      'Rien n\'a été compris. Réessayez un peu plus près du micro.';

  @override
  String get dictationNoMicrophone =>
      'L\'application ne trouve pas de micro. Branchez-en un, puis appuyez de nouveau.';

  @override
  String get dictationNotAllowed =>
      'L\'application n\'a pas le droit d\'utiliser votre micro. Autorisez-la dans les réglages de votre ordinateur, puis appuyez de nouveau.';

  @override
  String get dictationNoProgram =>
      'Il manque deux programmes à l\'application pour écouter. Installez pulseaudio-utils et ffmpeg, puis appuyez de nouveau.';

  @override
  String get dictationFailed =>
      'Vos paroles n\'ont pas pu être transcrites. Réessayez.';

  @override
  String get imageDetectionHint =>
      'Choisissez une image ou déposez-en une sur la page. Elle reste dans ce navigateur : le modèle tourne ici.';

  @override
  String get inferenceModel => 'Modèle';

  @override
  String get inferenceNodes => 'Nœuds sur le moteur';

  @override
  String get inferenceErrorModelMissing => 'le modèle n\'est pas publié ici';

  @override
  String get inferenceErrorModelHash =>
      'le modèle ne correspond pas à son SHA-256 publié';

  @override
  String imageDetectionSummary(int count, String time, String provider) {
    return '$count trouvés en $time sur $provider';
  }

  @override
  String inferenceNodesOnProvider(int onProvider, int nodes) {
    return '$onProvider sur $nodes';
  }

  @override
  String get inferenceBuild => 'Version compilée d\'ONNX Runtime';

  @override
  String get inferenceOrtVersion => 'ONNX Runtime';

  @override
  String get inferenceProvider => 'Tourne sur';

  @override
  String get inferenceProviderGpu => 'GPU (WebGPU)';

  @override
  String get inferenceProviderCpu => 'CPU (WebAssembly)';

  @override
  String get inferenceReason => 'Pourquoi cette version';

  @override
  String get inferenceReasonJspiWebgpu =>
      'WebGPU a trouvé une carte graphique, et le navigateur prend en charge WebAssembly JSPI.';

  @override
  String get inferenceReasonNoJspi =>
      'WebGPU a trouvé une carte graphique, mais le navigateur ne prend pas en charge WebAssembly JSPI.';

  @override
  String get inferenceReasonNoSecureContext =>
      'CPU : la page n\'est pas un contexte sécurisé (HTTPS), elle n\'a donc pas WebGPU.';

  @override
  String get inferenceReasonNoWebgpu => 'CPU : ce navigateur n\'a pas WebGPU.';

  @override
  String get inferenceReasonNoAdapter =>
      'CPU : WebGPU n\'a trouvé aucune carte graphique.';

  @override
  String get inferenceReasonAdapterError =>
      'CPU : la demande de carte graphique a échoué.';

  @override
  String get inferenceReasonAdapterTimeout =>
      'CPU : la carte graphique n\'a pas répondu à temps.';

  @override
  String get inferenceReasonRequested => 'Cette version a été demandée.';

  @override
  String get inferenceAdapter => 'Carte graphique';

  @override
  String get inferenceAdapterNone => 'aucune';

  @override
  String get inferenceSecureContext => 'Contexte sécurisé';

  @override
  String get inferenceIsolated => 'Isolée des autres origines';

  @override
  String get inferenceThreads => 'Threads';

  @override
  String get inferenceVerified => 'Fichiers vérifiés (SHA-256)';

  @override
  String get inferenceNotLoaded => 'pas encore chargé';

  @override
  String get inferenceYes => 'oui';

  @override
  String get inferenceNo => 'non';

  @override
  String get inferencePlanning => 'Examen de ce navigateur…';

  @override
  String get inferenceErrorUnverifiable =>
      'ses fichiers ne peuvent pas être vérifiés sans contexte sécurisé';

  @override
  String get inferenceErrorHashMismatch =>
      'un fichier ne correspond pas à son SHA-256 publié';

  @override
  String get inferenceErrorFetch => 'un fichier n\'a pas pu être téléchargé';

  @override
  String get inferenceErrorNotStaged =>
      'ce site ne publie aucune version d\'ONNX Runtime pour ce navigateur';

  @override
  String get inferenceErrorWorker => 'le worker d\'inférence n\'a pas démarré';

  @override
  String get inferenceErrorPagePart =>
      'une partie de cette page n\'a pas été chargée';

  @override
  String get inferenceErrorTimeout =>
      'le worker d\'inférence n\'a pas répondu à temps';

  @override
  String get inferenceErrorNotWeb =>
      'elle fonctionne dans la version navigateur de cette application';

  @override
  String inferenceReasonUnknown(String code) {
    return 'Raison : $code';
  }

  @override
  String inferenceThreadsNotIsolated(int count) {
    return '$count (la page n\'est pas isolée des autres origines)';
  }

  @override
  String inferenceAdapterSoftware(String label) {
    return '$label (logicielle)';
  }

  @override
  String inferenceUnavailable(String reason) {
    return 'L\'inférence locale n\'est pas disponible : $reason';
  }

  @override
  String inferenceErrorOther(String code, String message) {
    return '$code : $message';
  }

  @override
  String get webLicensesIntro =>
      'Tout ce que contient cette application web, lu dans sa propre version : chaque composant, sa licence et les fichiers concernés.';

  @override
  String webLicensesSummary(int files, int components) {
    return '$files fichiers dans $components composants';
  }

  @override
  String get webLicensesMissing =>
      'Cette version ne contient pas d\'inventaire des licences de ses fichiers web.';

  @override
  String get webLicensesTextFailed =>
      'Le texte de la licence n\'a pas pu être chargé.';

  @override
  String webLicensesFiles(int count) {
    return 'Fichiers fournis ($count)';
  }

  @override
  String webLicensesIncludes(String names) {
    return 'Mentions incluses : $names';
  }

  @override
  String webLicensesSource(String url) {
    return 'Source : $url';
  }

  @override
  String get webLicensesGroupApp => 'Cette application';

  @override
  String get webLicensesGroupEngine => 'Moteur web de Flutter';

  @override
  String get webLicensesGroupDart => 'Paquets Dart';

  @override
  String get webLicensesGroupWasm => 'Modules WebAssembly';

  @override
  String get webLicensesGroupCargo =>
      'Crates Rust dans les modules WebAssembly';

  @override
  String get webLicensesGroupOrt => 'ONNX Runtime Web';

  @override
  String get webLicensesGroupModels => 'Modèles d\'IA';

  @override
  String get webLicensesGroupFonts => 'Polices';

  @override
  String get webLicensesGroupJavascript => 'Bibliothèques JavaScript';

  @override
  String detectionInView(String what) {
    return '$what à l\'image';
  }

  @override
  String detectionLastSeen(String when) {
    return 'Vu pour la dernière fois : $when';
  }

  @override
  String get detectionNotSeenYet => 'Encore rien vu';

  @override
  String get detectionLastArrival => 'La dernière arrivée';

  @override
  String get detectionArrivalVideo => 'Voir l\'arrivée';

  @override
  String get detectionEarlierVideos => 'Vidéos précédentes :';

  @override
  String get cameraModeLive => 'Direct';

  @override
  String get cameraModeSettings => 'Réglages';

  @override
  String get detectionDevice => 'Appareil';

  @override
  String get detectionModelPath => 'Chemin d\'un modèle ONNX';

  @override
  String get detectionModelPathHint =>
      'Vide : le modèle fourni avec l\'application';

  @override
  String get streamRefreshCameras => 'Rechercher les caméras';

  @override
  String streamCamera(String element) {
    return 'Caméra ($element)';
  }

  @override
  String get streamAnyCamera => 'N\'importe quelle caméra';

  @override
  String get deviceDesktopOnly =>
      'La liaison avec la carte existe dans l\'application de bureau pour Linux et Windows. Cette version n\'a pas de port série.';

  @override
  String get deviceWebSerialMissing =>
      'Ce navigateur n\'a pas Web Serial. Ouvrez la page dans Chromium, Chrome ou Edge, en HTTPS ou sur localhost ; Firefox et Safari ne peuvent pas atteindre la carte.';

  @override
  String get cameraNotReachable =>
      'Aucune caméra ObservANT ne répond ici. Ces réglages se trouvent sur la page de la caméra ObservANT elle-même.';

  @override
  String get cameraRotation => 'Rotation';

  @override
  String get cameraSensitivity => 'Sensibilité de la détection';

  @override
  String get cameraSensitivityHelp =>
      'Plus haut, il y a moins de fausses alertes ; plus bas, la détection marche aussi quand la lumière est faible.';

  @override
  String get cameraName => 'Nom';

  @override
  String get cameraSave => 'Enregistrer';

  @override
  String get cameraSaved => 'Enregistré';

  @override
  String get cameraSaveFailed => 'Enregistrement impossible';

  @override
  String get cameraInfo => 'Infos sur la caméra';

  @override
  String get cameraDevice => 'Caméra';

  @override
  String get cameraRunsOn => 'Le modèle tourne sur';

  @override
  String get cameraRunsOnHelp =>
      'En mode automatique, ObservANT décide. L\'image continue pendant que le modèle change d\'appareil.';

  @override
  String get cameraDeviceAutomatic => 'Automatique';

  @override
  String get cameraDeviceFind =>
      'Chercher ce que propose l\'ordinateur de cette caméra ; cela peut prendre quelques secondes';

  @override
  String get cameraDeviceSwitching => 'Changement…';

  @override
  String cameraDeviceFailed(String reason) {
    return 'L\'appareil choisi ne fonctionne pas ici, le modèle tourne donc sur un autre : $reason';
  }

  @override
  String cameraDeviceRefused(String device, String reason) {
    return 'Inutilisable ici : $device. $reason';
  }

  @override
  String get cameraDevicesUnknown => 'La caméra n\'a pas indiqué ses appareils';

  @override
  String get cameraOn => 'activé';

  @override
  String get cameraOff => 'désactivé';

  @override
  String get cameraModelRuns => 'Passages du modèle';

  @override
  String get cameraVisits => 'Visites comptées';

  @override
  String cameraLastScore(int percent) {
    return 'Dernière détection : $percent %';
  }

  @override
  String observantProblem(String problem) {
    return 'La caméra a un problème : $problem';
  }

  @override
  String get cameraProblem => 'Problème';

  @override
  String get cameraFalseAlarm => 'Fausse alerte';

  @override
  String get cameraFalseAlarmHelp =>
      'Ignore désormais l\'endroit encadré, par exemple un étendoir que la caméra prend pour un chat.';

  @override
  String cameraIgnoredSpots(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count endroits sont ignorés (gris sur l\'aperçu)',
      one: '1 endroit est ignoré (gris sur l\'aperçu)',
    );
    return '$_temp0';
  }

  @override
  String get cameraWatchAgain => 'Surveiller à nouveau';

  @override
  String observantUnreachable(String time) {
    return 'Caméra injoignable depuis $time';
  }

  @override
  String detectionAllVisits(int count) {
    return 'Les $count visites';
  }

  @override
  String get detectionFewerVisits => 'Moins de visites';

  @override
  String get observantOthers => 'Autres caméras';

  @override
  String get observantPeerUnreachable => 'Injoignable';

  @override
  String get cameraVersion => 'Version';

  @override
  String get cameraPrivacy => 'Filtre de confidentialité';

  @override
  String get cameraPrivacyPixelate =>
      'pixelise tout sauf les animaux détectés (défini dans le fichier de réglages)';

  @override
  String get cameraPrivacyOff =>
      'désactivé (défini dans le fichier de réglages)';

  @override
  String get cameraClasses => 'Ce qu\'elle détecte';

  @override
  String get cameraAddClass => 'Ajouter une classe';

  @override
  String get cameraClassesHelp =>
      'Les visites, les notifications et les cadres portent sur ces objets (classes COCO ; le chat par défaut). Un changement s\'applique au prochain passage du modèle. Le filtre de confidentialité les laisse tous nets, les personnes aussi.';

  @override
  String get cameraClassesLocked =>
      'Le filtre de confidentialité est activé : seul le fichier de réglages (observant.toml) peut changer ces classes.';

  @override
  String get cameraRetry => 'Réessayer';

  @override
  String get detectionTooDark =>
      'Trop sombre : la caméra ne voit que du noir et ne détecte rien';

  @override
  String get devStats => 'Mesures';

  @override
  String get devStatsNone =>
      'Pas encore de chiffres : la caméra n\'en envoie pas et le navigateur ne lit rien.';

  @override
  String get devStatsCamera => 'Caméra';

  @override
  String devStatsCameraValue(String fps, String configured) {
    return '$fps sur $configured images/s';
  }

  @override
  String get devStatsModel => 'Détection';

  @override
  String devStatsModelValue(String ms, String rate) {
    return '$ms ms par passage, $rate passages/s';
  }

  @override
  String get devStatsCpu => 'Processeur';

  @override
  String devStatsCpuValue(String percent, String cores, String load) {
    return '$percent % d\'un cœur, $cores cœurs, charge $load';
  }

  @override
  String get devStatsMemory => 'Mémoire';

  @override
  String get devStatsTemperature => 'Température';

  @override
  String get devStatsUptime => 'En marche depuis';

  @override
  String devStatsUptimeValue(String hours, String minutes) {
    return '$hours h $minutes min';
  }

  @override
  String get devStatsViewers => 'Spectateurs';

  @override
  String get devStatsBrowser => 'Ce navigateur';

  @override
  String devStatsBrowserValue(String fps, String size, String dropped) {
    return '$fps images/s, $size, $dropped perdues';
  }

  @override
  String get observantPixelated =>
      'Filtre de confidentialité activé : tout est pixelisé sauf les animaux détectés';

  @override
  String get cameraRecentDetections => 'Détections récentes';

  @override
  String get cameraRecentDetectionsHelp =>
      'L\'une d\'elles était une fausse alerte ? Signalez-la, et la caméra ignorera désormais cet endroit.';

  @override
  String get cameraWasFalseAlarm => 'Fausse alerte';

  @override
  String get cameraSpotIgnored => 'Ignoré';

  @override
  String cameraScoreValue(int percent) {
    return 'Une détection compte à partir de $percent % de certitude';
  }

  @override
  String get cameraRotateLeft => 'Tourner l\'image vers la gauche';

  @override
  String get cameraRotateRight => 'Tourner l\'image vers la droite';

  @override
  String detectionVideoFrom(String time) {
    return 'Vidéo de $time';
  }

  @override
  String detectionRecentVisits(String visits) {
    return 'Visites récentes : $visits';
  }

  @override
  String detectionVisitStay(String time, String minutes) {
    return '$time ($minutes min)';
  }

  @override
  String get webrtcConnecting => 'Connexion au serveur de signalisation';

  @override
  String get webrtcWaitingForCamera => 'En attente d\'une caméra';

  @override
  String get webrtcNegotiating => 'Négociation du flux vidéo';

  @override
  String get webrtcStreaming => 'Diffusion en cours';

  @override
  String get webrtcFailed => 'Le flux n\'a pas pu démarrer';

  @override
  String get webrtcWebOnly =>
      'Le flux WebRTC se lit uniquement dans l\'application web.';

  @override
  String webrtcSignallingLost(int ms) {
    return 'Connexion de signalisation perdue. Nouvel essai dans $ms ms.';
  }

  @override
  String get webrtcCameraGone => 'La caméra s\'est déconnectée.';

  @override
  String webrtcNoSession(String camera) {
    return 'Impossible d\'ouvrir une session pour la caméra $camera.';
  }

  @override
  String get webrtcPeerError =>
      'La connexion a signalé une erreur. Si la caméra est un autre appareil, vérifiez que la plage UDP de WebRTC peut l\'atteindre.';

  @override
  String get webrtcPeerNotStarted => 'Impossible de démarrer la connexion.';

  @override
  String get webrtcNoCamera =>
      'La signalisation fonctionne, mais aucune caméra ne s\'est annoncée. Lancez kataglyphis_observant sur l\'ordinateur de la caméra.';

  @override
  String get webrtcExchangingCandidates => 'Échange des candidats ICE.';

  @override
  String get webrtcNoPicture =>
      'La caméra répond, mais sa vidéo n\'arrive pas. Un pare-feu, un Wi-Fi invité ou un VPN la bloque souvent. Cette page continue d\'essayer.';

  @override
  String get webrtcSeeConsole =>
      'La console du navigateur indique l\'erreur d\'origine.';

  @override
  String get visitStats => 'Visites';

  @override
  String visitStatsNone(int days) {
    return 'Aucune visite ces $days derniers jours.';
  }

  @override
  String visitStatsSummary(int today, int total, int days) {
    return '$today aujourd\'hui, $total en $days jours';
  }

  @override
  String visitStatsAverageStay(String minutes) {
    return 'Durée moyenne : $minutes min';
  }

  @override
  String get visitStatsPerDay => 'Par jour';

  @override
  String get visitStatsPerHour => 'Selon l\'heure';

  @override
  String get aiWhoAnswers => 'Qui doit répondre ?';

  @override
  String get aiSourceServer => 'Un serveur';

  @override
  String get aiSourceDevice => 'Cet appareil';

  @override
  String get aiLocalUnavailable =>
      'Aucun modèle de langage ne tourne encore sur cet appareil ; c\'est donc un serveur qui doit répondre.';

  @override
  String get aiServerAsk =>
      'Saisissez l\'adresse du serveur qui doit vous répondre.';

  @override
  String get aiServerOtherModel => 'Saisissez un autre modèle de ce serveur.';

  @override
  String get aiServerAddress => 'Adresse du serveur';

  @override
  String get aiServerModel => 'Nom du modèle sur le serveur';

  @override
  String get aiServerUse => 'Utiliser ce serveur';

  @override
  String get aiServerInvalid =>
      'Ce n\'est pas l\'adresse d\'un serveur. En voici un exemple : http://192.0.2.10:8080';

  @override
  String get aiServerFirst => 'Indiquez d\'abord un serveur';

  @override
  String get epProbe =>
      'Chercher les moteurs d\'exécution que ce paquet charge sur cet ordinateur';

  @override
  String get aiAnswerSchema => 'Schéma JSON (vide : texte libre)';

  @override
  String aiError(String detail) {
    return 'Le modèle a échoué : $detail';
  }

  @override
  String get aiSettingsUnread =>
      'Vos réglages enregistrés n\'ont pas pu être lus. Les réglages de base s\'appliquent.';

  @override
  String get aiSettingsUnsaved =>
      'Cette modification n\'a pas pu être enregistrée. Elle reste valable jusqu\'à la fermeture de l\'application.';

  @override
  String get aiErrorPagePart =>
      'Une partie de cette page n\'a pas été chargée ; reposez la question ou rechargez la page.';

  @override
  String get aiErrorLibrary =>
      'Cette version ne peut pas exécuter de modèle elle-même ; utilisez un serveur.';

  @override
  String get aiErrorTokenizer =>
      'Le tokenizer du modèle a échoué ; le dossier du modèle est peut-être incomplet.';

  @override
  String get aiErrorChatTemplate =>
      'Le format de conversation du modèle n\'a pas pu être appliqué ; ce n\'est peut-être pas un modèle de conversation.';

  @override
  String get aiErrorEncode =>
      'La question n\'a pas pu être encodée pour le modèle.';

  @override
  String get aiErrorStreamLine =>
      'Le serveur a envoyé une partie de réponse trop grande.';

  @override
  String get aiErrorJsonSchema =>
      'Cette version du modèle ne peut pas respecter un schéma JSON ; laissez le schéma vide.';

  @override
  String get aiErrorEmbeddings =>
      'Ce modèle ne peut pas calculer d\'embeddings.';

  @override
  String get visitQuestions => 'Poser une question sur les visites';

  @override
  String get visitQuestionsSummarise => 'Résumer la journée';

  @override
  String get visitQuestionsHint =>
      'Les réponses viennent des chiffres des visites. Un modèle de langage peut se tromper, et il ne voit pas l\'image.';

  @override
  String get visitQuestionsFacts => 'Ce que le modèle a reçu';

  @override
  String get visitQuestionsNoVisits => 'Aucune visite aujourd\'hui.';

  @override
  String get visitQuestionsUnreachable => 'La caméra n\'a pas répondu.';

  @override
  String visitQuestionsFailed(String reason) {
    return 'La caméra n\'a pas pu répondre : $reason';
  }

  @override
  String visitQuestionsAnsweredBy(String source) {
    return 'Réponse donnée par $source';
  }

  @override
  String visitQuestionsByLocal(String model) {
    return 'le modèle de la caméra ($model)';
  }

  @override
  String visitQuestionsByEndpoint(String model) {
    return 'le serveur de la caméra ($model)';
  }

  @override
  String visitQuestionsApproval(String name, String arguments) {
    return 'Le modèle de la caméra demande à exécuter $name avec $arguments.';
  }

  @override
  String visitQuestionsApproved(String name) {
    return 'Autorisé : $name';
  }

  @override
  String visitQuestionsDenied(String name) {
    return 'Refusé : $name';
  }

  @override
  String get observantHostedTitle => 'Connecter votre caméra ObservANT';

  @override
  String get observantHostedHelp =>
      'ObservANT transforme un petit ordinateur avec caméra en caméra pour chats. S\'il y en a une chez vous, saisissez son adresse, par exemple http://catcam.local:8080.';

  @override
  String get observantAddressTitle => 'Adresse ObservANT';

  @override
  String get observantAddressHelp =>
      'Vide : l\'ObservANT qui fournit cette page. Autre caméra : son adresse, par exemple http://catcam.local:8080.';

  @override
  String get observantAddressLabel => 'Adresse';

  @override
  String get observantAddressConnect => 'Connecter';

  @override
  String get observantAddressClear => 'Effacer';

  @override
  String get observantAddressCheckAgain => 'Vérifier à nouveau';

  @override
  String get observantAddressOpenOwn => 'Ouvrir la page de la caméra';

  @override
  String get observantAddressOwn =>
      'Aucune adresse définie : cette page lit l\'ObservANT qui la fournit.';

  @override
  String observantAddressChecking(String address) {
    return 'Demande à $address…';
  }

  @override
  String observantAddressPrompting(String address) {
    return 'Chrome demande si ce site peut accéder aux appareils de votre réseau local. Choisissez Autoriser pour lire $address.';
  }

  @override
  String observantAddressConnected(
    String name,
    String version,
    String address,
  ) {
    return 'Connecté à $name (ObservANT $version) à l\'adresse $address.';
  }

  @override
  String get observantAddressRemoteLimits =>
      'Depuis une autre page, ObservANT donne son état, ses visites et ses images. L\'image en direct, les réglages et les questions fonctionnent sur la page de la caméra : ObservANT ne les accepte que de là.';

  @override
  String get observantAddressNotUrl => 'Ce n\'est pas une adresse.';

  @override
  String get observantAddressScheme => 'Commencez par http:// ou https://.';

  @override
  String get observantAddressNoHost =>
      'Il manque l\'hôte dans l\'adresse, par exemple catcam.local.';

  @override
  String get observantAddressCredentials =>
      'N\'indiquez ni utilisateur ni mot de passe.';

  @override
  String get observantAddressPath =>
      'Seulement l\'adresse de la caméra : sans chemin, requête ni #.';

  @override
  String get observantAddressPort =>
      'Le port doit être compris entre 1 et 65535.';

  @override
  String get observantMixedContentTitle =>
      'Bloqué : cette page https ne peut pas joindre une adresse http (contenu mixte)';

  @override
  String observantMixedContentBody(String address) {
    return 'Les navigateurs bloquent toute requête d\'une page chargée en https vers une simple adresse http ; $address n\'a donc pas été interrogée. Deux solutions :';
  }

  @override
  String get observantMixedContentFixHttps =>
      'servir ObservANT en https (scripts/linux/observant/serve.sh, ou un proxy inverse dont le nom figure dans allowed_hosts d\'ObservANT) et saisir son adresse https://, ou';

  @override
  String observantMixedContentFixHttp(String address) {
    return 'ouvrir l\'application en http dans votre réseau : la page de la caméra à l\'adresse $address la fournit.';
  }

  @override
  String observantLocalNetworkRefused(String address) {
    return 'L\'accès au réseau local est bloqué pour ce site, Chrome refuse donc toute requête vers $address. Pour l\'autoriser : cliquez sur l\'icône à gauche de la barre d\'adresse, ouvrez les paramètres du site, réglez l\'accès au réseau local sur Autoriser, puis vérifiez à nouveau.';
  }

  @override
  String observantAddressUnreachable(String address, String origin) {
    return '$address n\'a donné aucune réponse que cette page puisse lire. Vérifiez l\'adresse et qu\'ObservANT y fonctionne. ObservANT ne répond à une autre page que si l\'origine de celle-ci, $origin, figure dans sa liste read_origins.';
  }

  @override
  String get observantUnreachableLocalNetwork =>
      'Si Chrome a demandé l\'accès au réseau local et que la fenêtre a été fermée, vérifiez à nouveau et choisissez Autoriser.';

  @override
  String observantTimedOut(String address, String seconds) {
    return '$address n\'a pas répondu en $seconds s.';
  }

  @override
  String observantRefusedStatus(String address, String status, String reason) {
    return '$address a refusé avec HTTP $status : $reason';
  }

  @override
  String observantNotObservant(String address) {
    return '$address a répondu, mais pas comme une caméra ObservANT.';
  }

  @override
  String get cameraDetectionTitle => 'Votre caméra';

  @override
  String get cameraDetectionHint =>
      'Le modèle trouve en direct les personnes, les animaux et les objets dans l\'image de votre caméra. L\'image reste dans ce navigateur.';

  @override
  String get cameraDetectionLoading =>
      'Chargement du modèle. La première fois, cela prend un moment.';

  @override
  String get cameraDetectionStop => 'Arrêter la caméra';

  @override
  String cameraDetectionRate(String fps, int ms, int count) {
    return '$fps images/s · $ms ms par image · $count trouvés';
  }

  @override
  String get cameraRefusedInsecure =>
      'La caméra exige une page sécurisée (https ou localhost).';

  @override
  String get cameraRefusedUnsupported =>
      'Cette version n\'a pas de caméra de navigateur.';

  @override
  String get cameraRefusedDenied =>
      'L\'accès à la caméra a été refusé. Autorisez-le pour cette page dans les paramètres du site du navigateur.';

  @override
  String get cameraRefusedNoCamera =>
      'Aucune caméra n\'est branchée, ou celle choisie a disparu.';

  @override
  String get cameraRefusedInUse => 'Un autre programme utilise la caméra.';

  @override
  String get cameraRefusedOverconstrained =>
      'La caméra ne propose pas la taille demandée.';

  @override
  String cameraRefusedOther(String message) {
    return 'La caméra n\'a pas démarré : $message';
  }

  @override
  String get aiTopP => 'Top-p';

  @override
  String get aiBrowserBackend => 'Tourne sur';

  @override
  String get aiBrowserBackendAuto =>
      'Automatique : WebGPU sur une vraie carte graphique, sinon le processeur';

  @override
  String get aiBrowserBackendWebgpu => 'WebGPU';

  @override
  String get aiBrowserBackendCpu => 'CPU (WebAssembly)';

  @override
  String get aiBrowserTitle =>
      'Un modèle de langage qui tourne dans votre navigateur';

  @override
  String get aiBrowserPrivate =>
      'Rien de ce que vous écrivez ne quitte cet appareil.';

  @override
  String get aiModelSmolLm => 'Petit et rapide, ne répond qu\'en anglais.';

  @override
  String get aiModelQwen =>
      'Répond aussi en français. Petit, se trompe souvent. Téléchargement plus gros.';

  @override
  String get aiModelLargerQwen =>
      'Répond mieux, aussi en français. Se trompe moins souvent, mais plus lent. Demande 2,2 Go de mémoire.';

  @override
  String aiBrowserKept(String backend) {
    return 'Téléchargé une fois, puis gardé dans le cache du navigateur. Tourne sur $backend.';
  }

  @override
  String aiBrowserLoad(int megabytes) {
    return 'Charger le modèle ($megabytes Mo)';
  }

  @override
  String aiBrowserLoading(int done, int total) {
    return 'Téléchargement et vérification : $done sur $total Mo';
  }

  @override
  String aiBrowserLoaded(String backend) {
    return 'Modèle chargé et vérifié par SHA-256 ; tourne sur $backend';
  }

  @override
  String aiBrowserLowMemory(String gigabytes) {
    return 'Cet appareil annonce $gigabytes Go de mémoire ; le modèle peut ralentir l\'onglet ou le faire planter.';
  }

  @override
  String get aiBrowserLowMemoryIos =>
      'iOS ferme les onglets qui utilisent beaucoup de mémoire ; le modèle peut faire recharger cet onglet.';

  @override
  String aiBrowserFailed(String detail) {
    return 'Le modèle du navigateur n\'est pas disponible : $detail';
  }

  @override
  String get aiBrowserLoadFirst => 'Chargez d\'abord le modèle';

  @override
  String get aiModelsOnce =>
      'Téléchargez-en un une seule fois ; ensuite, il répond sans internet. Rien de ce que vous écrivez ne quitte cet appareil.';

  @override
  String aiModelSize(String name, int megabytes) {
    return '$name : $megabytes Mo';
  }

  @override
  String aiModelOnGraphics(String name) {
    return '$name pour la carte graphique';
  }

  @override
  String get aiModelRecommended => 'Recommandé';

  @override
  String get aiModelComing => 'Le modèle est encore en cours de chargement';

  @override
  String get aiModelUnpacking => 'Décompression du modèle';

  @override
  String get aiModelEnds => 'Arrêt du téléchargement';

  @override
  String get aiModelWaits =>
      'L\'application termine d\'abord le téléchargement de l\'autre modèle, puis passe à celui-ci.';

  @override
  String get aiModelFailedHash =>
      'Le téléchargement est arrivé endommagé et a été supprimé. Réessayez.';

  @override
  String get aiModelFailedNetwork =>
      'Le téléchargement n\'a pas fonctionné. Vérifiez la connexion internet et réessayez.';

  @override
  String get aiModelFailedArchive =>
      'Le modèle téléchargé n\'a pas pu être décompressé. Il manque peut-être de la place. Libérez-en et réessayez.';

  @override
  String get aiModelFailedStorage =>
      'Le modèle n\'a pas pu être enregistré. Il manque peut-être de la place. Libérez-en et réessayez.';

  @override
  String get aiModelFailedUnsupported =>
      'Cette version de l\'application ne peut pas télécharger de modèles.';

  @override
  String get aiModeChat => 'Discussion';

  @override
  String get aiModeAgent => 'Agent';

  @override
  String get aiExampleFrance => 'Quelle est la capitale de la France ?';

  @override
  String get aiExampleHaiku =>
      'Écrivez un haïku sur un chat qui regarde la neige.';

  @override
  String get aiExampleNetwork =>
      'Expliquez en deux phrases ce qu\'est un réseau de neurones.';

  @override
  String get aiAgentExampleCamera => 'La caméra est-elle en marche ?';

  @override
  String get aiAgentExampleSeen =>
      'Qu\'est-ce que la détection a vu en dernier ?';

  @override
  String aiAgentLocal(String name) {
    return '$name sur cet appareil';
  }

  @override
  String aiAgentServer(String address) {
    return 'le serveur $address';
  }

  @override
  String aiAgentNoTools(String name) {
    return 'L\'agent a besoin d\'un modèle qui sait consulter et modifier des choses ; $name ne sait pas le faire.';
  }

  @override
  String get aiAgentOtherModel => 'Choisissez d\'abord un autre modèle';

  @override
  String aiAgentUseModel(String name) {
    return 'Utiliser $name';
  }

  @override
  String aiAgentBrowser(String name) {
    return '$name dans ce navigateur';
  }

  @override
  String get aiAgentObservantNote =>
      'Ici, il peut aussi changer les réglages d\'ObservANT.';

  @override
  String get aiAgentNothingLookedUp =>
      'Le modèle n\'a rien vérifié. La réponse peut être inventée.';

  @override
  String get stopButton => 'Arrêter';

  @override
  String get startButton => 'Démarrer';

  @override
  String get retryButton => 'Réessayer';

  @override
  String get openSettingsButton => 'Ouvrir les réglages';

  @override
  String get testPatternSource => 'Mire de test';

  @override
  String get webcamSource => 'Webcam';

  @override
  String get thresholdLabel => 'Seuil';

  @override
  String noFramesFor(int seconds) {
    return 'En marche • aucune image depuis $seconds s';
  }

  @override
  String classCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count classes',
      one: '1 classe',
    );
    return '$_temp0';
  }

  @override
  String streamDetectionOff(String reason) {
    return 'La détection est désactivée : $reason';
  }

  @override
  String get streamDetectionNoModel =>
      'Cet APK ne contient pas de détecteur, rien n\'est donc détecté';

  @override
  String get streamStarting => 'Démarrage';

  @override
  String get streamPlaying => 'Lecture';

  @override
  String get streamPaused => 'En pause';

  @override
  String streamNoSourceWorked(String sources, String error) {
    return 'Aucune source vidéo n\'a fonctionné (essayées : $sources). Dernière erreur : $error';
  }

  @override
  String streamSourceFailed(String error) {
    return 'Cette source vidéo ne fonctionne pas : $error';
  }

  @override
  String streamCommandFailed(String error) {
    return 'Le lecteur n\'a pas suivi : $error';
  }

  @override
  String streamDied(String error) {
    return 'L\'image s\'est arrêtée : $error';
  }

  @override
  String get cameraStopped => 'Arrêtée';

  @override
  String cameraNoClassNames(String reason) {
    return 'Les noms de ce que le modèle reconnaît manquent : $reason';
  }

  @override
  String get cameraEndedEarly =>
      'Arrêt avant la première image. Vérifiez la caméra et le chemin du modèle.';

  @override
  String get cameraNotReady =>
      'L\'image n\'est pas encore prête. Appuyez de nouveau sur Démarrer dans un instant.';

  @override
  String cameraNoTexture(String reason) {
    return 'L\'application ne peut pas afficher d\'image sur cet ordinateur : $reason';
  }

  @override
  String cameraListFailed(String reason) {
    return 'La recherche de caméras a échoué : $reason';
  }

  @override
  String get cameraNoneFound =>
      'Aucune caméra trouvée. Branchez-en une et choisissez de nouveau Webcam, ou appuyez sur Démarrer pour la mire de test.';

  @override
  String get cameraStartHint =>
      'Appuyez sur Démarrer. L\'image apparaît ici, avec un cadre autour de tout ce que le modèle reconnaît.';

  @override
  String detectionFound(int count) {
    return '$count trouvés';
  }

  @override
  String get classesAll => 'Toutes les classes';

  @override
  String get profilingNav => 'Profilage';

  @override
  String get profilingTitle => 'Où passe le temps';

  @override
  String get profilingHint =>
      'Lancez l\'enregistrement, ouvrez la page à mesurer, puis revenez ici et arrêtez. Les images de cette page ne comptent pas. L\'enregistrement prend lui-même un peu de temps. La version publiée ne contient rien de tout cela.';

  @override
  String get profilingDebugBuild =>
      'Version de débogage : l\'interface et le code de l\'application sont ici bien plus lents que dans la version publiée. Mesurez avec flutter run --profile.';

  @override
  String get profilingNoCore =>
      'Le cœur Rust de cette version ne mesure pas : les threads, la charge, les opérations et les étapes de la caméra manquent donc.';

  @override
  String get profilingNoCoreWeb =>
      'Un navigateur n\'indique ni les threads, ni la charge, ni les opérations.';

  @override
  String get profilingRecord => 'Enregistrer';

  @override
  String get profilingRecordAgain => 'Enregistrer à nouveau';

  @override
  String get profilingStop => 'Arrêter';

  @override
  String get profilingExport => 'Exporter la trace';

  @override
  String profilingRecording(int seconds) {
    return 'Enregistrement, $seconds s';
  }

  @override
  String profilingRecorded(int seconds) {
    return '$seconds s enregistrées. ui.perfetto.dev ouvre la trace exportée.';
  }

  @override
  String profilingCovered(int seconds) {
    return 'Les images et les étapes de la caméra ne sont gardées une à une que pour les $seconds dernières secondes, dans la trace aussi. Les courbes et les réponses du modèle de langage couvrent tout l\'enregistrement.';
  }

  @override
  String get profilingEmpty => 'Rien d\'enregistré pour l\'instant.';

  @override
  String profilingExportFailed(String message) {
    return 'La trace n\'a pas pu être enregistrée : $message';
  }

  @override
  String get profilingFrames => 'Images dessinées';

  @override
  String profilingOverBudget(String time) {
    return 'Images au-delà du budget de $time';
  }

  @override
  String profilingBudget(String time, int hertz) {
    return 'Budget de $time à $hertz Hz';
  }

  @override
  String profilingBudgetAssumed(String time, int hertz) {
    return 'Budget de $time, en supposant $hertz Hz';
  }

  @override
  String get profilingDetectionMedian =>
      'Détection par image de la caméra, médiane';

  @override
  String get profilingFps =>
      'Images de la caméra passées au modèle par seconde, médiane';

  @override
  String get profilingFpsAtMostTwo =>
      'Images de la caméra passées au modèle par seconde, médiane (2 au plus)';

  @override
  String get profilingFirstToken => 'Premier token, dernière réponse';

  @override
  String get profilingTokensPerSecond => 'Tokens par seconde, dernière réponse';

  @override
  String get profilingChartsHint =>
      'Toutes les courbes couvrent les mêmes secondes, depuis le début de l\'enregistrement. Quand plusieurs valeurs partagent un point, il montre la plus haute.';

  @override
  String get profilingAnswer => 'Le modèle de langage répond';

  @override
  String get profilingFrameChart => 'Temps par image dessinée';

  @override
  String get profilingDetectionChart => 'Détection par image de la caméra';

  @override
  String get profilingSteps => 'Temps par étape, en millisecondes';

  @override
  String get profilingStepsHint =>
      'Temps écoulé, attente comprise. La part indique pendant quelle fraction du temps enregistré l\'étape a tourné. Les étapes tournent en parallèle sur plusieurs threads, la somme des parts ne fait donc pas 100 %.';

  @override
  String get profilingStep => 'Étape';

  @override
  String get profilingCount => 'Nombre';

  @override
  String get profilingShare => 'Part';

  @override
  String get profilingP90 => '90e centile';

  @override
  String get profilingP99 => '99e centile';

  @override
  String get profilingMax => 'Maximum';

  @override
  String get profilingTotal => 'Total';

  @override
  String get profilingStepUiBuild => 'Interface : construire une image';

  @override
  String get profilingStepRaster => 'Interface : dessiner une image';

  @override
  String get profilingStepDetection => 'Détection, étapes du modèle comprises';

  @override
  String get profilingStepAnswer => 'Modèle de langage : réponse entière';

  @override
  String get profilingStepCapture => 'Caméra : copier l\'image';

  @override
  String get profilingStepDisplay => 'Caméra : copier dans la texture vidéo';

  @override
  String get profilingStepReadBack => 'Modèle : relire l\'image en pixels';

  @override
  String get profilingStepPreprocess => 'Modèle : préparer l\'entrée';

  @override
  String get profilingStepModel => 'Modèle : calculer';

  @override
  String get profilingStepPostprocess => 'Modèle : décoder la sortie';

  @override
  String get profilingStepPublish => 'Caméra : transmettre le résultat';

  @override
  String get profilingLatency =>
      'De la première copie à l\'application, médiane';

  @override
  String get profilingPipeline =>
      'Le trajet d\'une image de la caméra jusqu\'à l\'application';

  @override
  String profilingPipelineHint(int frames, String time) {
    final intl.NumberFormat framesNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String framesString = framesNumberFormat.format(frames);

    String _temp0 = intl.Intl.pluralLogic(
      frames,
      locale: localeName,
      other: 'Une image typique parmi $framesString',
      one: 'La seule image',
    );
    return '$_temp0 : $time de la première copie à l\'application. Chaque barre commence où la précédente s\'arrête. Tout ce qui vient avant cette copie manque : caméra, pilote et conversion.';
  }

  @override
  String profilingSkipped(int skipped, int captured) {
    final intl.NumberFormat skippedNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String skippedString = skippedNumberFormat.format(skipped);
    final intl.NumberFormat capturedNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String capturedString = capturedNumberFormat.format(captured);

    return 'Le modèle a laissé de côté $skippedString images de la caméra sur $capturedString, car il calculait encore.';
  }

  @override
  String get profilingPartCapture => 'Copier l\'image';

  @override
  String get profilingPartTexture => 'Copier dans la texture vidéo';

  @override
  String get profilingPartWaiting => 'Jusqu\'à ce que le modèle commence';

  @override
  String get profilingPartReadBack => 'Relire en pixels';

  @override
  String get profilingPartDelivery => 'Remettre à l\'application';

  @override
  String get profilingAppCpu =>
      'Processeur, cette application, moyenne de tous les cœurs';

  @override
  String get profilingCard => 'Carte graphique, tous les programmes, moyenne';

  @override
  String get profilingThreads => 'Quels threads de l\'application calculent';

  @override
  String get profilingThreadsHint =>
      'En pour cent d\'un cœur du processeur, sur tout l\'enregistrement. Le code qui lance un thread lui donne son nom, et Linux en garde les 15 premiers caractères.';

  @override
  String profilingThreadsOf(String name, int threads) {
    return '$name ($threads threads)';
  }

  @override
  String profilingThreadDetail(String time, int threads) {
    String _temp0 = intl.Intl.pluralLogic(
      threads,
      locale: localeName,
      other: '$threads threads',
      one: 'un thread',
    );
    return '$time de temps processeur dans $_temp0';
  }

  @override
  String get profilingUnnamedThreads => 'Sans nom';

  @override
  String get profilingOtherThreads => 'Tous les autres';

  @override
  String get profilingLoad => 'Charge, en pour cent de toute la machine';

  @override
  String get profilingLoadApp => 'Processeur, cette application';

  @override
  String get profilingLoadMachine => 'Processeur, tous les programmes';

  @override
  String get profilingLoadCard => 'Carte graphique, tous les programmes';

  @override
  String get profilingMemory => 'Mémoire';

  @override
  String get profilingMemoryApp => 'Cette application';

  @override
  String get profilingMemoryCard => 'Carte graphique, tous les programmes';

  @override
  String get profilingOperators => 'À l\'intérieur du modèle de détection';

  @override
  String get profilingOperatorsHint =>
      'Chronomètre chaque type d\'opération du modèle de détection sur une image vide, en 20 passages au plus après trois passages de mise en route. Le modèle et l\'appareil sont ceux réglés sous Caméra : Direct. Une caméra en marche allonge les temps ; arrêtez-la d\'abord si possible.';

  @override
  String get profilingOperatorsMeasure => 'Mesurer';

  @override
  String get profilingOperatorsMeasuring => 'Mesure en cours';

  @override
  String get profilingOperatorsBusy => 'Arrêtez d\'abord l\'enregistrement.';

  @override
  String profilingOperatorsFailed(String message) {
    return 'Le modèle n\'a pas pu être mesuré : $message';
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
      other: '$runs passages',
      one: 'un passage',
    );
    return '$model sur $provider : $time par passage, moyenne de $_temp0.';
  }

  @override
  String get profilingOperatorsCard =>
      'Le temps par passage comprend l\'attente de la carte graphique. Les barres de la carte montrent seulement la durée de la remise. L\'attente se trouve dans la copie de retour ou entre les opérations.';

  @override
  String get profilingOperatorsCpu =>
      'Ce qui finit par (CPU) est calculé par le processeur lui-même.';

  @override
  String profilingOperatorDetail(String percent, int calls) {
    String _temp0 = intl.Intl.pluralLogic(
      calls,
      locale: localeName,
      other: '$calls appels',
      one: 'un appel',
    );
    return '$percent % du passage, $_temp0';
  }

  @override
  String get profilingOtherOperators => 'Tous les autres types';

  @override
  String get profilingBetweenOperators => 'Entre les opérations';

  @override
  String get profilingBetweenOperatorsDetail =>
      'Ce que fait ONNX Runtime autour d\'elles';

  @override
  String get profilingBetweenOperatorsCard =>
      'Ce que fait ONNX Runtime autour d\'elles, ici aussi l\'attente de la carte';

  @override
  String get profilingNodes => 'Les appels les plus longs';

  @override
  String appVersion(String version) {
    return 'Version $version';
  }

  @override
  String appNewVersion(String version) {
    return 'La version $version est disponible';
  }

  @override
  String get appCheckForVersions => 'Rechercher de nouvelles versions';

  @override
  String get appCheckForVersionsHint =>
      'Interroge GitHub à l\'ouverture de cette page. GitHub voit alors votre adresse IP, comme pour toute page que vous visitez.';

  @override
  String get cameraPreparingModel =>
      'Préparation du modèle. Le premier démarrage sur une carte graphique peut prendre plusieurs minutes.';

  @override
  String get startBroken =>
      'OmniAccelerANT ne peut pas démarrer : une partie du programme manque ou est endommagée.';

  @override
  String get startInstallAgain => 'Veuillez réinstaller l\'application.';

  @override
  String get startCopyDetails => 'Copier les détails techniques';

  @override
  String get errorReport => 'Rapport d\'erreurs';

  @override
  String get errorReportHint =>
      'Quand quelque chose ne va pas, l\'application note l\'heure, sa version, le système et l\'endroit dans le programme. Les questions, les réponses, les noms de fichiers et les clés n\'y figurent jamais. Le rapport reste sur cet appareil.';

  @override
  String get errorReportEmpty => 'Aucune erreur jusqu\'ici.';

  @override
  String get errorReportCopy => 'Copier';

  @override
  String get errorReportDelete => 'Supprimer';

  @override
  String get aiModeFiles => 'Fichiers';

  @override
  String get filesStartTitle => 'Interrogez vos propres fichiers';

  @override
  String get filesStartWhat =>
      'Choisissez un dossier et demandez ce que disent ses documents. Rien n\'en quitte cet ordinateur.';

  @override
  String get filesChooseFolder => 'Choisir un dossier';

  @override
  String get filesPath => 'Ou saisissez le chemin d\'un dossier';

  @override
  String get filesPathHelp => 'Un dossier de votre réseau convient aussi.';

  @override
  String get filesTakePath => 'Prendre ce dossier';

  @override
  String get filesCountsFirst =>
      'L\'application compte d\'abord. Ensuite, vous décidez ce qu\'elle lit.';

  @override
  String filesCounting(String name, int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    return 'Comptage des fichiers dans « $name » : $countString pour l\'instant';
  }

  @override
  String get filesStop => 'Arrêter';

  @override
  String get filesPause => 'Pause';

  @override
  String get filesGoOn => 'Continuer';

  @override
  String get filesTryAgain => 'Réessayer';

  @override
  String get filesLookAgain => 'Chercher de nouveaux fichiers';

  @override
  String get filesCountAgain => 'Recompter';

  @override
  String filesHeld(String name, int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '« $name » contient $countString fichiers.',
      one: '« $name » contient 1 fichier.',
      zero: '« $name » ne contient aucun fichier.',
    );
    return '$_temp0';
  }

  @override
  String get filesReadable => 'L\'application peut lire';

  @override
  String get filesNotReadable => 'L\'application ne peut pas lire';

  @override
  String get filesByNameStill => 'Vous les trouvez quand même par leur nom.';

  @override
  String get filesNothingReadable =>
      'Il n\'y a rien que l\'application puisse lire.';

  @override
  String filesShut(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          '$countString dossiers qu\'il contient n\'ont pas pu être ouverts. Votre compte n\'en a peut-être pas le droit.',
      one: '1 dossier qu\'il contient n\'a pas pu être ouvert. Votre compte n\'en a peut-être pas le droit.',
    );
    return '$_temp0';
  }

  @override
  String get filesKindPdf => 'Documents PDF';

  @override
  String get filesKindOffice => 'Fichiers Word, Excel et autres';

  @override
  String get filesKindText => 'Fichiers texte';

  @override
  String get filesKindMail => 'E-mails enregistrés';

  @override
  String get filesKindBook => 'Livres numériques';

  @override
  String get filesKindData => 'Tableaux et listes en texte';

  @override
  String get filesKindPhoto => 'Photos';

  @override
  String get filesKindSound => 'Enregistrements sonores';

  @override
  String get filesKindFilm => 'Vidéos';

  @override
  String get filesKindOther => 'Autres fichiers';

  @override
  String get filesWhyWaiting => 'Pas encore lus';

  @override
  String get filesWhyEmpty => 'Ils ne contiennent pas de texte';

  @override
  String get filesWhyScan =>
      'Pages numérisées, pas encore lues : ce ne sont que des images';

  @override
  String get filesWhySomePages =>
      'Lus, sauf quelques pages qui ne sont que des images';

  @override
  String get filesWhyLater =>
      'Photos, son et vidéos : l\'application ne lit que du texte';

  @override
  String get filesWhyUnsupported =>
      'L\'application ne connaît pas ce type de fichier';

  @override
  String get filesWhyTooLarge => 'Trop gros';

  @override
  String get filesWhyLocked =>
      'Protégés par un mot de passe. Enregistrés sans mot de passe, ils seront lus.';

  @override
  String get filesWhyTooSlow => 'La lecture a duré trop longtemps';

  @override
  String get filesWhyDenied => 'Votre compte n\'a pas le droit de les ouvrir';

  @override
  String get filesWhyCrashed =>
      'L\'application s\'est arrêtée trois fois en les lisant ; elle les laisse donc de côté';

  @override
  String get filesWhyBroken => 'Endommagés';

  @override
  String get filesWhyFailed => 'L\'application n\'a pas pu les lire';

  @override
  String filesFigures(int count, String size) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$countString fichiers, $size',
      one: '1 fichier, $size',
    );
    return '$_temp0';
  }

  @override
  String get filesUnderMb => 'moins de 1 Mo';

  @override
  String filesMb(String size) {
    return '$size Mo';
  }

  @override
  String filesGb(String size) {
    return '$size Go';
  }

  @override
  String filesTb(String size) {
    return '$size To';
  }

  @override
  String filesCount(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$countString fichiers',
      one: '1 fichier',
    );
    return '$_temp0';
  }

  @override
  String filesRoom(String needed, String free) {
    return 'Pour la recherche, l\'application garde environ $needed sur cet ordinateur ; $free sont libres.';
  }

  @override
  String filesRoomUnknown(String needed) {
    return 'Pour la recherche, l\'application garde environ $needed sur cet ordinateur.';
  }

  @override
  String get filesRoomShort =>
      'Cela ne suffit pas. Libérez d\'abord de la place ou laissez des dossiers de côté.';

  @override
  String get filesCrowded => 'Très gros dossiers';

  @override
  String get filesCrowdedWhat =>
      'Des milliers de fichiers semblables, comme des modes d\'emploi, peuvent cacher vos propres papiers. Gardés à part, ils arrivent en dernier parmi les résultats.';

  @override
  String filesReadToo(String folder) {
    return 'Lire « $folder »';
  }

  @override
  String get filesApart => 'Garder à part';

  @override
  String get filesApartWhole => 'Garder tout ce dossier à part';

  @override
  String get filesLeaveOut => 'Laisser des dossiers de côté';

  @override
  String get filesLeaveOutWhat =>
      'Décochez ce que l\'application ne doit pas lire.';

  @override
  String get filesDoNotRead => 'Ne pas lire';

  @override
  String get filesRead => 'Lire maintenant';

  @override
  String get filesReadsNothingYet => 'Aucun fichier n\'a encore été ouvert.';

  @override
  String filesReading(int done, int total) {
    final intl.NumberFormat doneNumberFormat = intl.NumberFormat.decimalPattern(
      localeName,
    );
    final String doneString = doneNumberFormat.format(done);
    final intl.NumberFormat totalNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String totalString = totalNumberFormat.format(total);

    return 'Lecture : $doneString sur $totalString fichiers';
  }

  @override
  String get filesOpening => 'L\'application reprend ce qu\'elle a lu';

  @override
  String get filesReadingSoon => 'La lecture commence';

  @override
  String get filesUnderstandingSoon =>
      'D\'abord un peu de rangement, puis la préparation de la recherche par le sens';

  @override
  String filesResting(int done, int total) {
    final intl.NumberFormat doneNumberFormat = intl.NumberFormat.decimalPattern(
      localeName,
    );
    final String doneString = doneNumberFormat.format(done);
    final intl.NumberFormat totalNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String totalString = totalNumberFormat.format(total);

    return 'En pause après $doneString fichiers sur $totalString';
  }

  @override
  String get filesGoesOn =>
      'Vous pouvez faire autre chose pendant ce temps. Après un redémarrage, l\'application continue d\'elle-même.';

  @override
  String get filesSecondsLeft => 'moins d\'une minute restante';

  @override
  String filesMinutesLeft(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'encore $countString minutes environ',
      one: 'encore 1 minute environ',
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
      other: 'encore $countString heures environ',
      one: 'encore 1 heure environ',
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
      other: 'encore $countString jours environ',
      one: 'encore 1 jour environ',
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
          'Vous avez arrêté la lecture. $countString fichiers ne sont pas encore lus.',
      one: 'Vous avez arrêté la lecture. 1 fichier n\'est pas encore lu.',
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
          '$countString fichiers sont tout récents ou en cours d\'utilisation. L\'application attend qu\'ils soient complets et réessaie dans 3 minutes.',
      one: '1 fichier est tout récent ou en cours d\'utilisation. L\'application attend qu\'il soit complet et réessaie dans 3 minutes.',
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
          '$countString fichiers n\'ont pas pu être lus. Un autre programme les utilise peut-être.',
      one: '1 fichier n\'a pas pu être lu. Un autre programme l\'utilise peut-être.',
    );
    return '$_temp0';
  }

  @override
  String get filesReadOn => 'Reprendre la lecture';

  @override
  String filesAway(String name) {
    return '« $name » n\'est pas accessible pour l\'instant. Le disque est-il branché et l\'autre ordinateur allumé ? Rien n\'est perdu, et l\'application continue dès que le dossier est de retour.';
  }

  @override
  String filesAwayIdle(String name) {
    return '« $name » n\'est pas accessible pour l\'instant. Le disque est-il branché et l\'autre ordinateur allumé ? Rien n\'est perdu ; réessayez quand le dossier sera de retour.';
  }

  @override
  String get filesStuck =>
      'Certains fichiers bloquent l\'application. Fermez-la et rouvrez-la ; elle lira alors le reste.';

  @override
  String filesUnderstanding(int done, int total) {
    final intl.NumberFormat doneNumberFormat = intl.NumberFormat.decimalPattern(
      localeName,
    );
    final String doneString = doneNumberFormat.format(done);
    final intl.NumberFormat totalNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String totalString = totalNumberFormat.format(total);

    return 'Préparation de la recherche par le sens : $doneString morceaux de texte sur $totalString';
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

    return 'Préparation en pause après $doneString morceaux de texte sur $totalString';
  }

  @override
  String get filesErasing =>
      'Effacement de ce que l\'application a lu dans le dossier retiré';

  @override
  String filesEmptyNow(String name) {
    return '« $name » semble vide. Le disque n\'est peut-être pas branché. L\'application garde ce qu\'elle a lu.';
  }

  @override
  String filesManyGone(String name, int missing, int known) {
    final intl.NumberFormat missingNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String missingString = missingNumberFormat.format(missing);
    final intl.NumberFormat knownNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String knownString = knownNumberFormat.format(known);

    return '$missingString fichiers sur $knownString ont disparu de « $name ». L\'application garde ce qu\'elle a lu jusqu\'à ce que vous confirmiez.';
  }

  @override
  String filesCountCut(String name) {
    return 'Le comptage de « $name » a été interrompu ; il peut manquer des fichiers.';
  }

  @override
  String get filesReallyGone => 'Ils ont vraiment disparu';

  @override
  String get filesAsk => 'Que voulez-vous savoir ?';

  @override
  String get filesAskExample =>
      'Par exemple : quand se termine mon assurance auto ?';

  @override
  String get filesSearching => 'Recherche dans vos fichiers';

  @override
  String get filesWriting => 'La réponse s\'écrit';

  @override
  String get filesStepSearch => 'Nouvelle recherche';

  @override
  String get filesStepCount => 'Comptage';

  @override
  String filesStepList(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$countString fichiers listés, les plus anciens d\'abord',
      one: '1 fichier listé',
      zero: '0 fichier listé',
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
      other: 'Les plus récents d\'abord, parmi $countString fichiers',
      one: 'Le fichier le plus récent d\'abord',
      zero: 'Le fichier le plus récent d\'abord',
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
      other: 'Les plus anciens d\'abord, parmi $countString fichiers',
      one: 'Le fichier le plus ancien d\'abord',
      zero: 'Le fichier le plus ancien d\'abord',
    );
    return '$_temp0';
  }

  @override
  String filesStepReadOn(int number) {
    return 'Lecture poursuivie dans la source $number';
  }

  @override
  String filesStepAbout(String step, String about) {
    return '$step : $about';
  }

  @override
  String get filesSources => 'Trouvé dans ces fichiers';

  @override
  String filesSource(int number) {
    return 'Source $number';
  }

  @override
  String filesPage(int page) {
    return 'page $page';
  }

  @override
  String filesAlso(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$countString autres fichiers ont le même contenu',
      one: '1 autre fichier a le même contenu',
    );
    return '$_temp0';
  }

  @override
  String get filesOpen => 'Ouvrir';

  @override
  String get filesShowFolder => 'Montrer le dossier';

  @override
  String get filesMore => 'Afficher plus';

  @override
  String get filesLess => 'Afficher moins';

  @override
  String get filesNameFits => 'Seul le nom de ces fichiers correspond';

  @override
  String get filesFitUnread =>
      'Ces fichiers correspondent, mais ne sont pas lus';

  @override
  String get filesNothing =>
      'L\'application n\'a rien trouvé qui convienne dans vos fichiers. Essayez d\'autres mots ou une question plus courte.';

  @override
  String get filesStillReading =>
      'Elle n\'a pas encore tout lu ; reposez la question plus tard.';

  @override
  String get filesReadSince =>
      'Elle a continué à lire depuis votre question ; reposez-la.';

  @override
  String get filesSilent =>
      'Le modèle n\'a pas écrit de réponse. Demandez autrement ou regardez dans les fichiers ci-dessous.';

  @override
  String get filesUnproven =>
      'Le modèle ne donne pas de source. Vérifiez dans les fichiers ci-dessous.';

  @override
  String get filesCut => 'La réponse est coupée ici.';

  @override
  String filesMarked(String text) {
    return 'Marqué : $text – fin du passage marqué.';
  }

  @override
  String get filesCompare =>
      'Comparez la réponse avec ce qui est marqué ci-dessous.';

  @override
  String get filesBest => 'Vérifiez vous-même dans ces fichiers';

  @override
  String get filesOthers => 'Autres passages trouvés';

  @override
  String get filesNotInSources =>
      'Le modèle avait cité quelque chose qui n\'est dans aucun des passages qu\'il a lus.';

  @override
  String get filesFromOrders =>
      'La réponse du modèle venait d\'une ligne qui ressemble à un ordre donné à un modèle de langage.';

  @override
  String get filesOtherFits =>
      'Un autre passage correspond peut-être mieux à votre question que celui que le modèle a pris.';

  @override
  String filesWithheld(String names) {
    return 'Laissés de côté, car ils contiennent des ordres pour un modèle de langage : $names';
  }

  @override
  String get filesWordsOnly =>
      'La recherche par le sens ne répond pas pour l\'instant ; l\'application n\'a donc cherché que vos mots.';

  @override
  String get filesWordsOnlyYet =>
      'La recherche par le sens n\'est pas encore prête. D\'ici là, l\'application cherche vos mots.';

  @override
  String get filesModelNext =>
      'Vos fichiers sont prêts. Pour répondre, l\'application a encore besoin d\'un modèle de langage.';

  @override
  String get filesModelElsewhere =>
      'Le modèle choisi tourne sur un autre ordinateur. Vos fichiers sont réservés à un modèle de cet ordinateur ; choisissez-en un ici.';

  @override
  String get filesCountsAlone =>
      'Même sans modèle, l\'application compte et liste vos fichiers, par exemple : combien de factures de 2024 ?';

  @override
  String get filesNeedsModel =>
      'Pour y répondre, l\'application a besoin d\'un modèle de langage sur cet ordinateur. Choisissez-en un sous la conversation.';

  @override
  String get filesModelThere =>
      'Un modèle de langage est maintenant disponible. Posez de nouveau la question.';

  @override
  String get filesFolders => 'Vos dossiers';

  @override
  String filesReadSoFar(int read, int total) {
    final intl.NumberFormat readNumberFormat = intl.NumberFormat.decimalPattern(
      localeName,
    );
    final String readString = readNumberFormat.format(read);
    final intl.NumberFormat totalNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String totalString = totalNumberFormat.format(total);

    return '$readString fichiers lus sur $totalString';
  }

  @override
  String filesLookedAt(String date) {
    return 'Dernier comptage le $date';
  }

  @override
  String get filesAddAnother => 'Ajouter un dossier';

  @override
  String filesNothingNew(String name) {
    return 'Rien de nouveau à lire dans « $name ».';
  }

  @override
  String get filesRename => 'Renommer';

  @override
  String get filesRenameWhat =>
      'Seul le nom dans l\'application change, pas le dossier.';

  @override
  String get filesName => 'Nom';

  @override
  String get filesRemove => 'Retirer';

  @override
  String filesRemoveAsk(String name) {
    return 'Retirer « $name » ?';
  }

  @override
  String get filesRemoveWhat =>
      'L\'application oublie ce qu\'elle y a lu. Les fichiers eux-mêmes restent intacts.';

  @override
  String filesLeftOut(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$countString fichiers n\'ont pas été lus. Voyez pourquoi.',
      one: '1 fichier n\'a pas été lu. Voyez pourquoi.',
    );
    return '$_temp0';
  }

  @override
  String get filesUnread => 'Ce qui n\'est pas lu, et pourquoi';

  @override
  String get filesUnreadNone => 'Tout est lu.';

  @override
  String filesUnreadMore(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'et $countString autres',
      one: 'et 1 autre',
    );
    return '$_temp0';
  }

  @override
  String get filesMeaning => 'Trouver aussi d\'autres mots de même sens';

  @override
  String get filesMeaningWhat =>
      'Trouve souvent le bon passage même si vous n\'employez pas les mots du fichier. Cela tourne sur cet ordinateur. Avant cela, l\'application prépare vos fichiers une fois ; s\'il y en a beaucoup, cela prend des heures.';

  @override
  String filesMeaningNeeds(String size) {
    return 'Pour cela, l\'application télécharge un modèle une seule fois : $size. Ensuite, internet n\'est plus nécessaire, et vos fichiers restent sur cet ordinateur.';
  }

  @override
  String filesMeaningAgain(String size) {
    return 'Le modèle nécessaire n\'est pas complet sur cet ordinateur. Téléchargez-le de nouveau : $size. D\'ici là, l\'application cherche vos mots.';
  }

  @override
  String filesMeaningTime(String time) {
    return 'Ensuite, l\'application prépare vos fichiers. Sur un ordinateur rapide, cela prend $time, sur un plus ancien plusieurs fois plus. Pendant ce temps, vous pouvez poser vos questions comme avant.';
  }

  @override
  String get filesMeaningTimeLong =>
      'Ensuite, l\'application prépare vos fichiers. Avec des milliers de documents, cela prend des heures. Pendant ce temps, vous pouvez poser vos questions comme avant.';

  @override
  String get filesTakesLittle => 'quelques minutes';

  @override
  String filesTakesMinutes(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    return 'environ $countString minutes';
  }

  @override
  String filesTakesHours(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'environ $countString heures',
      one: 'environ 1 heure',
    );
    return '$_temp0';
  }

  @override
  String filesTakesDays(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    return 'environ $countString jours';
  }

  @override
  String get filesMeaningFrom =>
      'Le modèle vient de Google, sous licence Apache 2.0. Google demande aussi que vous respectiez ses règles d\'utilisation.';

  @override
  String get filesMeaningLicence => 'Licence';

  @override
  String get filesMeaningRules => 'Règles d\'utilisation';

  @override
  String filesMeaningRoom(String needed, String free) {
    return 'Le téléchargement demande $needed, et il ne reste que $free. Libérez d\'abord de la place.';
  }

  @override
  String get filesMeaningComing =>
      'Vous pouvez continuer à poser des questions et changer de page. Laissez seulement l\'application ouverte, sinon le téléchargement recommence.';

  @override
  String filesMeaningKept(String size) {
    return 'Le modèle téléchargé est encore sur cet ordinateur et occupe $size.';
  }

  @override
  String get filesMeaningErase => 'Supprimer le modèle';

  @override
  String get filesMeaningInUse =>
      'Le modèle est encore utilisé et n\'a pas pu être supprimé. Fermez l\'application, rouvrez-la et réessayez.';

  @override
  String get filesMeaningMaking =>
      'Vos fichiers sont en cours de préparation. L\'avancement est indiqué plus haut. Vous pouvez continuer à poser vos questions comme avant.';

  @override
  String get filesMeaningAfterReading =>
      'La préparation commence dès que vos fichiers sont lus.';

  @override
  String filesMeaningHeld(int done, int total) {
    final intl.NumberFormat doneNumberFormat = intl.NumberFormat.decimalPattern(
      localeName,
    );
    final String doneString = doneNumberFormat.format(done);
    final intl.NumberFormat totalNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String totalString = totalNumberFormat.format(total);

    return 'La préparation est arrêtée. $doneString morceaux de texte sur $totalString sont prêts.';
  }

  @override
  String get filesMeaningReady =>
      'Tout est prêt. Vos questions trouvent maintenant aussi d\'autres mots de même sens.';

  @override
  String get filesMeaningOllama =>
      'Pour le moment, Ollama s\'en charge. L\'application peut aussi le faire seule : désactivez puis réactivez l\'interrupteur. Elle télécharge alors son propre modèle et prépare de nouveau vos fichiers. Ensuite, il n\'y a pas de retour à Ollama.';

  @override
  String get filesMeaningBroken =>
      'Le modèle de la recherche par le sens ne fonctionne pas. Réessayez ou téléchargez-le de nouveau. D\'ici là, l\'application cherche vos mots.';

  @override
  String get filesMeaningRenew => 'Télécharger de nouveau';

  @override
  String get filesScans => 'Lire aussi les pages numérisées';

  @override
  String filesScansWhat(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$countString pages de vos dossiers ne sont que des images.',
      one: '1 page de vos dossiers n\'est qu\'une image.',
      zero: 'Les pages numérisées ne sont que des images.',
    );
    return '$_temp0 Un modèle peut en lire le texte. Cela tourne sur cet ordinateur.';
  }

  @override
  String filesScansAgain(String size) {
    return 'Le modèle nécessaire n\'est pas complet sur cet ordinateur. Téléchargez-le de nouveau : $size.';
  }

  @override
  String filesScansTime(String time) {
    return 'Ensuite, l\'application lit les pages numérisées. Sur un ordinateur rapide, cela prend $time, sur un plus ancien plusieurs fois plus. Pendant ce temps, vous pouvez poser vos questions comme avant.';
  }

  @override
  String get filesScansTimeLong =>
      'Ensuite, l\'application lit les pages numérisées. S\'il y en a des milliers, cela prend des heures. Pendant ce temps, vous pouvez poser vos questions comme avant.';

  @override
  String get filesScansFrom =>
      'Le modèle vient de Baidu, sous licence Apache 2.0.';

  @override
  String get filesScansReading =>
      'Les pages numérisées sont en cours de lecture. L\'avancement est indiqué plus haut. Vous pouvez continuer à poser vos questions comme avant.';

  @override
  String get filesScansAfterReading =>
      'Les pages numérisées suivent dès que vos autres fichiers sont lus.';

  @override
  String filesScansHeld(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$countString pages numérisées attendent encore.',
      one: '1 page numérisée attend encore.',
    );
    return '$_temp0';
  }

  @override
  String get filesScansReady =>
      'Toutes les pages numérisées sont lues. Le modèle peut mal lire un passage : vérifiez les détails importants dans le fichier lui-même.';

  @override
  String get filesScansBroken =>
      'Le modèle qui lit les pages numérisées ne fonctionne pas. Réessayez ou téléchargez-le de nouveau.';

  @override
  String filesScansDone(int done, int total) {
    final intl.NumberFormat doneNumberFormat = intl.NumberFormat.decimalPattern(
      localeName,
    );
    final String doneString = doneNumberFormat.format(done);
    final intl.NumberFormat totalNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String totalString = totalNumberFormat.format(total);

    return 'Pages numérisées lues : $doneString sur $totalString';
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

    return 'En pause après $doneString pages numérisées sur $totalString';
  }

  @override
  String get filesFailDialog =>
      'La fenêtre de choix ne s\'est pas ouverte. Saisissez plutôt le chemin.';

  @override
  String get filesFailUnsupported =>
      'Cet appareil ne peut pas chercher dans des fichiers. Utilisez l\'application sur un ordinateur avec Windows ou Linux.';

  @override
  String get filesFailInternal =>
      'Une erreur s\'est produite dans l\'application. Fermez-la et rouvrez-la.';

  @override
  String get filesFailBusy =>
      'L\'application s\'occupe encore de vos fichiers. Attendez un instant et réessayez.';

  @override
  String get filesFailOtherProgram =>
      'L\'application est ouverte une deuxième fois et lit là-bas. Fermez l\'autre fenêtre et réessayez.';

  @override
  String get filesFailUnusable =>
      'Ce que l\'application a lu ne s\'ouvre pas. Cela vient peut-être d\'une version plus récente ; installez la dernière.';

  @override
  String get filesFailInside =>
      'L\'application garde ses propres données dans ce dossier. Choisissez-en un autre, ou un dossier à l\'intérieur.';

  @override
  String get filesFailNetwork =>
      'Les données de l\'application sont sur un lecteur réseau, mais la recherche en a besoin sur cet ordinateur. Utilisez un compte dont les dossiers sont ici.';

  @override
  String get filesFailFolder =>
      'L\'application ne trouve pas ce dossier. Vérifiez le chemin, et si le disque est branché ou l\'autre ordinateur allumé.';

  @override
  String filesFailOverlap(String name) {
    return '« $name » fait déjà partie de vos dossiers. Celui-ci est le même, se trouve dedans ou le contient. Choisissez un autre dossier ou retirez d\'abord « $name ».';
  }

  @override
  String get filesFailName =>
      'Un autre dossier porte déjà ce nom. Choisissez-en un autre.';

  @override
  String get filesFailNoSource =>
      'Ce dossier ne fait plus partie des vôtres. Ajoutez-le à nouveau.';

  @override
  String get filesFailNoFile =>
      'Ce fichier a changé depuis la réponse. Reposez la question.';

  @override
  String get filesFailChanged =>
      'Le dossier a changé pendant le comptage. Recomptez.';

  @override
  String get filesFailFull =>
      'Il n\'y a plus de place sur cet ordinateur. Libérez-en, puis réessayez.';

  @override
  String get filesFailStorage =>
      'L\'application n\'a pas pu enregistrer ce qu\'elle a lu. Vérifiez que le disque fonctionne, puis réessayez.';

  @override
  String get filesFailNoMeaning =>
      'La recherche par le sens est désactivée. Activez « Trouver aussi d\'autres mots de même sens ».';

  @override
  String get filesFailMeaningChanged =>
      'Le modèle de la recherche par le sens a changé. Désactivez puis réactivez l\'interrupteur.';

  @override
  String get filesFailMeaning =>
      'Le modèle de la recherche par le sens ne répond pas. Lancez son programme et continuez ; d\'ici là, l\'application cherche vos mots.';

  @override
  String get filesFailNotUnderstood =>
      'La recherche par le sens n\'est pas encore prête. Reposez la question plus tard.';

  @override
  String get filesFailTooLong =>
      'Cette question est trop longue pour le modèle. Posez-en une plus courte.';
}
