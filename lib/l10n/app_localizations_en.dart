// ignore_for_file: deprecated_member_use

// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for English (`en`).
class AppLocalizationsEn extends AppLocalizations {
  AppLocalizationsEn([String locale = 'en']) : super(locale);

  @override
  String get imageDetectionNativeHint =>
      'Choose an image file. It stays on this device: the Rust core detects here.';

  @override
  String imageDetectionNativeSummary(int count, String time) {
    return '$count found in $time by the Rust core';
  }

  @override
  String get dictationSpeak => 'Speak instead of typing';

  @override
  String get dictationStop => 'Stop listening';

  @override
  String get dictationListening =>
      'The microphone is listening. Press it again when you have finished.';

  @override
  String get dictationWriting => 'Writing down your words…';

  @override
  String dictationModel(int megabytes) {
    return 'To write down what you say, the app downloads $megabytes MB once. Your voice never leaves this computer.';
  }

  @override
  String get dictationNotNow => 'Not now';

  @override
  String get dictationReady => 'Ready. Press the microphone and speak.';

  @override
  String get dictationNothing =>
      'Nothing could be understood. Try again, a little closer to the microphone.';

  @override
  String get dictationNoMicrophone =>
      'The app finds no microphone. Connect one, then press again.';

  @override
  String get dictationNotAllowed =>
      'The app may not use your microphone. Allow it in your computer\'s settings, then press again.';

  @override
  String get dictationNoProgram =>
      'The app needs two more programs to listen. Install pulseaudio-utils and ffmpeg, then press again.';

  @override
  String get dictationFailed =>
      'Your words could not be written down. Try again.';

  @override
  String get imageDetectionHint =>
      'Pick an image or drop one on the page. It stays in this browser: the model runs here.';

  @override
  String get inferenceModel => 'Model';

  @override
  String get inferenceNodes => 'Nodes on the provider';

  @override
  String get inferenceErrorModelMissing => 'the model is not published here';

  @override
  String get inferenceErrorModelHash =>
      'the model differs from its published SHA-256';

  @override
  String imageDetectionSummary(int count, String time, String provider) {
    return '$count found in $time on the $provider';
  }

  @override
  String inferenceNodesOnProvider(int onProvider, int nodes) {
    return '$onProvider of $nodes';
  }

  @override
  String get inferenceBuild => 'ONNX Runtime build';

  @override
  String get inferenceOrtVersion => 'ONNX Runtime';

  @override
  String get inferenceProvider => 'Runs on';

  @override
  String get inferenceProviderGpu => 'GPU (WebGPU)';

  @override
  String get inferenceProviderCpu => 'CPU (WebAssembly)';

  @override
  String get inferenceReason => 'Why this build';

  @override
  String get inferenceReasonJspiWebgpu =>
      'WebGPU answered with an adapter, and the browser has WebAssembly JSPI.';

  @override
  String get inferenceReasonNoJspi =>
      'WebGPU answered with an adapter, but the browser lacks WebAssembly JSPI.';

  @override
  String get inferenceReasonNoSecureContext =>
      'CPU: the page is not a secure context (HTTPS), so it has no WebGPU.';

  @override
  String get inferenceReasonNoWebgpu => 'CPU: this browser has no WebGPU.';

  @override
  String get inferenceReasonNoAdapter => 'CPU: WebGPU found no GPU adapter.';

  @override
  String get inferenceReasonAdapterError =>
      'CPU: the GPU adapter request failed.';

  @override
  String get inferenceReasonAdapterTimeout =>
      'CPU: the GPU adapter did not answer in time.';

  @override
  String get inferenceReasonRequested => 'This build was asked for.';

  @override
  String get inferenceAdapter => 'GPU adapter';

  @override
  String get inferenceAdapterNone => 'none';

  @override
  String get inferenceSecureContext => 'Secure context';

  @override
  String get inferenceIsolated => 'Cross-origin isolated';

  @override
  String get inferenceThreads => 'Threads';

  @override
  String get inferenceVerified => 'Files checked (SHA-256)';

  @override
  String get inferenceNotLoaded => 'not loaded yet';

  @override
  String get inferenceYes => 'yes';

  @override
  String get inferenceNo => 'no';

  @override
  String get inferencePlanning => 'Checking this browser…';

  @override
  String get inferenceErrorUnverifiable =>
      'its files cannot be checked without a secure context';

  @override
  String get inferenceErrorHashMismatch =>
      'a file differs from its published SHA-256';

  @override
  String get inferenceErrorFetch => 'a file could not be downloaded';

  @override
  String get inferenceErrorNotStaged =>
      'this site publishes no ONNX Runtime build for this browser';

  @override
  String get inferenceErrorWorker => 'the inference worker did not start';

  @override
  String get inferenceErrorPagePart => 'a part of this page did not load';

  @override
  String get inferenceErrorTimeout =>
      'the inference worker did not answer in time';

  @override
  String get inferenceErrorNotWeb =>
      'it runs in the browser version of this app';

  @override
  String inferenceReasonUnknown(String code) {
    return 'Reason: $code';
  }

  @override
  String inferenceThreadsNotIsolated(int count) {
    return '$count (the page is not cross-origin isolated)';
  }

  @override
  String inferenceAdapterSoftware(String label) {
    return '$label (software)';
  }

  @override
  String inferenceUnavailable(String reason) {
    return 'Local inference is unavailable: $reason';
  }

  @override
  String inferenceErrorOther(String code, String message) {
    return '$code: $message';
  }

  @override
  String get webLicensesIntro =>
      'Everything this web app ships, read from its own build: each component, its license and the files it covers.';

  @override
  String webLicensesSummary(int files, int components) {
    return '$files files in $components components';
  }

  @override
  String get webLicensesMissing =>
      'This build carries no license inventory of its web files.';

  @override
  String get webLicensesTextFailed => 'The license text could not be loaded.';

  @override
  String webLicensesFiles(int count) {
    return 'Shipped files ($count)';
  }

  @override
  String webLicensesIncludes(String names) {
    return 'Notices included: $names';
  }

  @override
  String webLicensesSource(String url) {
    return 'Source: $url';
  }

  @override
  String get webLicensesGroupApp => 'This app';

  @override
  String get webLicensesGroupEngine => 'Flutter web engine';

  @override
  String get webLicensesGroupDart => 'Dart packages';

  @override
  String get webLicensesGroupWasm => 'WebAssembly modules';

  @override
  String get webLicensesGroupCargo => 'Rust crates in the WebAssembly modules';

  @override
  String get webLicensesGroupOrt => 'ONNX Runtime Web';

  @override
  String get webLicensesGroupModels => 'AI models';

  @override
  String get webLicensesGroupFonts => 'Fonts';

  @override
  String get webLicensesGroupJavascript => 'JavaScript libraries';

  @override
  String detectionInView(String what) {
    return '$what in view';
  }

  @override
  String detectionLastSeen(String when) {
    return 'Last seen: $when';
  }

  @override
  String get detectionNotSeenYet => 'Nothing seen yet';

  @override
  String get detectionLastArrival => 'The last arrival';

  @override
  String get detectionArrivalVideo => 'Watch the arrival';

  @override
  String get detectionEarlierVideos => 'Earlier videos:';

  @override
  String get cameraModeLive => 'Live';

  @override
  String get cameraModeSettings => 'Settings';

  @override
  String get detectionDevice => 'Device';

  @override
  String get detectionModelPath => 'Path of an ONNX model';

  @override
  String get detectionModelPathHint =>
      'Empty: the model that comes with the app';

  @override
  String get streamRefreshCameras => 'Refresh cameras';

  @override
  String streamCamera(String element) {
    return 'Camera ($element)';
  }

  @override
  String get streamAnyCamera => 'Any camera';

  @override
  String get deviceDesktopOnly =>
      'The link to the board is built for the desktop app on Linux and Windows. This build has no serial port.';

  @override
  String get deviceWebSerialMissing =>
      'This browser has no Web Serial. Open the page in Chromium, Chrome or Edge, over HTTPS or on localhost; Firefox and Safari cannot reach the board.';

  @override
  String get cameraNotReachable =>
      'No ObservANT camera answers here. These settings live on an ObservANT camera\'s own page.';

  @override
  String get cameraRotation => 'Rotation';

  @override
  String get cameraSensitivity => 'Detection sensitivity';

  @override
  String get cameraSensitivityHelp =>
      'Higher means fewer false alarms; lower finds one in poor light too.';

  @override
  String get cameraName => 'Name';

  @override
  String get cameraSave => 'Save';

  @override
  String get cameraSaved => 'Saved';

  @override
  String get cameraSaveFailed => 'Could not save';

  @override
  String get cameraInfo => 'Camera info';

  @override
  String get cameraDevice => 'Camera';

  @override
  String get cameraRunsOn => 'The model runs on';

  @override
  String get cameraRunsOnHelp =>
      'Automatic lets ObservANT decide. The picture keeps streaming while the model moves.';

  @override
  String get cameraDeviceAutomatic => 'Automatic';

  @override
  String get cameraDeviceFind =>
      'Find what this camera\'s computer offers; it can take some seconds';

  @override
  String get cameraDeviceSwitching => 'Switching …';

  @override
  String cameraDeviceFailed(String reason) {
    return 'The chosen device does not work here, so the model runs on another one: $reason';
  }

  @override
  String cameraDeviceRefused(String device, String reason) {
    return 'Not usable here: $device. $reason';
  }

  @override
  String get cameraDevicesUnknown =>
      'The camera did not answer with its devices';

  @override
  String get cameraOn => 'on';

  @override
  String get cameraOff => 'off';

  @override
  String get cameraModelRuns => 'Model runs';

  @override
  String get cameraVisits => 'Visits counted';

  @override
  String cameraLastScore(int percent) {
    return 'Last detection: $percent %';
  }

  @override
  String observantProblem(String problem) {
    return 'The camera has a problem: $problem';
  }

  @override
  String get cameraProblem => 'Problem';

  @override
  String get cameraFalseAlarm => 'False alarm';

  @override
  String get cameraFalseAlarmHelp =>
      'Ignores the boxed spot from now on, such as a drying rack the camera takes for a cat.';

  @override
  String cameraIgnoredSpots(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count spots are ignored (grey on the preview)',
      one: '1 spot is ignored (grey on the preview)',
    );
    return '$_temp0';
  }

  @override
  String get cameraWatchAgain => 'Watch again';

  @override
  String observantUnreachable(String time) {
    return 'Camera unreachable since $time';
  }

  @override
  String detectionAllVisits(int count) {
    return 'All $count visits';
  }

  @override
  String get detectionFewerVisits => 'Fewer visits';

  @override
  String get observantOthers => 'Other cameras';

  @override
  String get observantPeerUnreachable => 'Not reachable';

  @override
  String get cameraVersion => 'Version';

  @override
  String get cameraPrivacy => 'Privacy filter';

  @override
  String get cameraPrivacyPixelate =>
      'pixelates all but the detected animals (set in the settings file)';

  @override
  String get cameraPrivacyOff => 'off (set in the settings file)';

  @override
  String get cameraClasses => 'What it detects';

  @override
  String get cameraAddClass => 'Add a class';

  @override
  String get cameraClassesHelp =>
      'Visits, notifications and boxes count these objects (COCO classes; cat is the default). A change applies at the next model run. The privacy filter keeps every one of them sharp, people too.';

  @override
  String get cameraClassesLocked =>
      'The privacy filter is on, so only the settings file (observant.toml) can change these.';

  @override
  String get cameraRetry => 'Try again';

  @override
  String get detectionTooDark =>
      'Too dark: the camera sees black and detects nothing';

  @override
  String get devStats => 'Stats';

  @override
  String get devStatsNone =>
      'No numbers yet: the camera reports none, and the browser plays nothing.';

  @override
  String get devStatsCamera => 'Camera';

  @override
  String devStatsCameraValue(String fps, String configured) {
    return '$fps of $configured fps';
  }

  @override
  String get devStatsModel => 'Detection';

  @override
  String devStatsModelValue(String ms, String rate) {
    return '$ms ms per run, $rate runs/s';
  }

  @override
  String get devStatsCpu => 'CPU';

  @override
  String devStatsCpuValue(String percent, String cores, String load) {
    return '$percent % of one core, $cores cores, load $load';
  }

  @override
  String get devStatsMemory => 'Memory';

  @override
  String get devStatsTemperature => 'Temperature';

  @override
  String get devStatsUptime => 'Running for';

  @override
  String devStatsUptimeValue(String hours, String minutes) {
    return '$hours h $minutes min';
  }

  @override
  String get devStatsViewers => 'Viewers';

  @override
  String get devStatsBrowser => 'This browser';

  @override
  String devStatsBrowserValue(String fps, String size, String dropped) {
    return '$fps fps, $size, $dropped dropped';
  }

  @override
  String get observantPixelated =>
      'Privacy filter on: everything but the detected animals is pixelated';

  @override
  String get cameraRecentDetections => 'Recent detections';

  @override
  String get cameraRecentDetectionsHelp =>
      'Was one of them a false alarm? Mark it, and the camera ignores that spot from now on.';

  @override
  String get cameraWasFalseAlarm => 'False alarm';

  @override
  String get cameraSpotIgnored => 'Ignored';

  @override
  String cameraScoreValue(int percent) {
    return 'A detection counts from $percent % certainty';
  }

  @override
  String get cameraRotateLeft => 'Turn the picture left';

  @override
  String get cameraRotateRight => 'Turn the picture right';

  @override
  String detectionVideoFrom(String time) {
    return 'Video from $time';
  }

  @override
  String detectionRecentVisits(String visits) {
    return 'Recent visits: $visits';
  }

  @override
  String detectionVisitStay(String time, String minutes) {
    return '$time ($minutes min)';
  }

  @override
  String get webrtcConnecting => 'Connecting to the signalling server';

  @override
  String get webrtcWaitingForCamera => 'Waiting for a camera';

  @override
  String get webrtcNegotiating => 'Negotiating the video stream';

  @override
  String get webrtcStreaming => 'Streaming';

  @override
  String get webrtcFailed => 'The stream could not be started';

  @override
  String get webrtcWebOnly => 'The WebRTC stream plays only in the web app.';

  @override
  String webrtcSignallingLost(int ms) {
    return 'Lost the signalling connection — retrying in $ms ms.';
  }

  @override
  String get webrtcCameraGone => 'The camera went offline.';

  @override
  String webrtcNoSession(String camera) {
    return 'Could not open a session for the camera $camera.';
  }

  @override
  String get webrtcPeerError =>
      'The connection reported an error. If the camera is another device, check that the WebRTC UDP range reaches it.';

  @override
  String get webrtcPeerNotStarted => 'Could not start the connection.';

  @override
  String get webrtcNoCamera =>
      'Signalling is up, but no camera has announced itself. Start kataglyphis_observant on the camera host.';

  @override
  String get webrtcExchangingCandidates => 'Exchanging ICE candidates.';

  @override
  String get webrtcNoPicture =>
      'The camera answers, but its video does not arrive. A firewall, a guest Wi-Fi or a VPN often blocks it. This page keeps trying.';

  @override
  String get webrtcSeeConsole =>
      'See the browser console for the underlying error.';

  @override
  String get visitStats => 'Visits';

  @override
  String visitStatsNone(int days) {
    return 'No visits in the last $days days.';
  }

  @override
  String visitStatsSummary(int today, int total, int days) {
    return '$today today, $total in $days days';
  }

  @override
  String visitStatsAverageStay(String minutes) {
    return 'Average stay: $minutes min';
  }

  @override
  String get visitStatsPerDay => 'Per day';

  @override
  String get visitStatsPerHour => 'By time of day';

  @override
  String get aiWhoAnswers => 'Who should answer?';

  @override
  String get aiSourceServer => 'A server';

  @override
  String get aiSourceDevice => 'This device';

  @override
  String get aiLocalUnavailable =>
      'No language model runs on this device yet, so a server has to answer.';

  @override
  String get aiServerAsk =>
      'Enter the address of the server that should answer you.';

  @override
  String get aiServerOtherModel => 'Enter another model that this server runs.';

  @override
  String get aiServerAddress => 'Address of the server';

  @override
  String get aiServerModel => 'Name of the model on the server';

  @override
  String get aiServerUse => 'Use this server';

  @override
  String get aiServerInvalid =>
      'This is not a server\'s address. One looks like this: http://192.0.2.10:8080';

  @override
  String get aiServerFirst => 'Enter a server first';

  @override
  String get epProbe =>
      'Find the providers this package loads on this computer';

  @override
  String get aiAnswerSchema => 'JSON schema (empty: free text)';

  @override
  String aiError(String detail) {
    return 'The model failed: $detail';
  }

  @override
  String get aiSettingsUnread =>
      'Your saved settings could not be read. The defaults apply now.';

  @override
  String get aiSettingsUnsaved =>
      'This change could not be saved. It holds until you close the app.';

  @override
  String get aiErrorPagePart =>
      'A part of this page did not load; ask again, or reload the page.';

  @override
  String get aiErrorLibrary =>
      'This version cannot run a model itself; use a server.';

  @override
  String get aiErrorTokenizer =>
      'The model\'s tokenizer failed; the model folder may be incomplete.';

  @override
  String get aiErrorChatTemplate =>
      'The model\'s chat template could not be applied; it may be no chat model.';

  @override
  String get aiErrorEncode =>
      'The question could not be encoded for the model.';

  @override
  String get aiErrorStreamLine =>
      'The server sent a part of its answer that is too large.';

  @override
  String get aiErrorJsonSchema =>
      'This model build cannot keep to a JSON schema; leave the schema empty.';

  @override
  String get aiErrorEmbeddings => 'This model cannot make embeddings.';

  @override
  String get visitQuestions => 'Ask about the visits';

  @override
  String get visitQuestionsSummarise => 'Summarise today';

  @override
  String get visitQuestionsHint =>
      'Answers come from the visit figures. A language model can be wrong, and it does not see the picture.';

  @override
  String get visitQuestionsFacts => 'What the model was told';

  @override
  String get visitQuestionsNoVisits => 'No visits today.';

  @override
  String get visitQuestionsUnreachable => 'The camera did not answer.';

  @override
  String visitQuestionsFailed(String reason) {
    return 'The camera could not answer: $reason';
  }

  @override
  String visitQuestionsAnsweredBy(String source) {
    return 'Answered by $source';
  }

  @override
  String visitQuestionsByLocal(String model) {
    return 'the camera\'s own model ($model)';
  }

  @override
  String visitQuestionsByEndpoint(String model) {
    return 'the camera\'s endpoint ($model)';
  }

  @override
  String visitQuestionsApproval(String name, String arguments) {
    return 'The camera\'s model asks to run $name with $arguments.';
  }

  @override
  String visitQuestionsApproved(String name) {
    return 'Approved: $name';
  }

  @override
  String visitQuestionsDenied(String name) {
    return 'Denied: $name';
  }

  @override
  String get observantHostedTitle => 'Connect your ObservANT camera';

  @override
  String get observantHostedHelp =>
      'ObservANT turns a small computer with a camera into a cat camera. If one runs in your home, enter its address, such as http://catcam.local:8080.';

  @override
  String get observantAddressTitle => 'ObservANT address';

  @override
  String get observantAddressHelp =>
      'Empty: the ObservANT that serves this page. Another camera: its address, such as http://catcam.local:8080.';

  @override
  String get observantAddressLabel => 'Address';

  @override
  String get observantAddressConnect => 'Connect';

  @override
  String get observantAddressClear => 'Clear';

  @override
  String get observantAddressCheckAgain => 'Check again';

  @override
  String get observantAddressOpenOwn => 'Open the camera\'s own page';

  @override
  String get observantAddressOwn =>
      'No address set: this page reads the ObservANT that serves it.';

  @override
  String observantAddressChecking(String address) {
    return 'Asking $address …';
  }

  @override
  String observantAddressPrompting(String address) {
    return 'Chrome asks whether this site may reach devices on your local network. Choose Allow to read $address.';
  }

  @override
  String observantAddressConnected(
    String name,
    String version,
    String address,
  ) {
    return 'Connected to $name (ObservANT $version) at $address.';
  }

  @override
  String get observantAddressRemoteLimits =>
      'From another page, ObservANT gives its status, visits and pictures. The live picture, settings and questions work on the camera\'s own page: ObservANT accepts them only from there.';

  @override
  String get observantAddressNotUrl => 'This is not an address.';

  @override
  String get observantAddressScheme => 'Start with http:// or https://.';

  @override
  String get observantAddressNoHost =>
      'The address needs a host, such as catcam.local.';

  @override
  String get observantAddressCredentials => 'Leave out user and password.';

  @override
  String get observantAddressPath =>
      'Only the camera\'s address: no path, query or #.';

  @override
  String get observantAddressPort => 'The port must be between 1 and 65535.';

  @override
  String get observantMixedContentTitle =>
      'Blocked: this https page cannot reach an http address (mixed content)';

  @override
  String observantMixedContentBody(String address) {
    return 'Browsers block every request from a page loaded over https to a plain http address, so $address was not asked. Either:';
  }

  @override
  String get observantMixedContentFixHttps =>
      'serve ObservANT over https (scripts/linux/observant/serve.sh, or a reverse proxy whose name is in ObservANT\'s allowed_hosts) and enter its https:// address, or';

  @override
  String observantMixedContentFixHttp(String address) {
    return 'open the app over http in your network: the camera\'s own page at $address serves it.';
  }

  @override
  String observantLocalNetworkRefused(String address) {
    return 'Local network access is blocked for this site, so Chrome refuses every request to $address. To allow it: click the icon left of the address bar, open Site settings, set Local network access to Allow, then check again.';
  }

  @override
  String observantAddressUnreachable(String address, String origin) {
    return '$address gave no answer this page may read. Check the address and that ObservANT runs there. ObservANT answers another page only when that page\'s origin, $origin, is in its read_origins list.';
  }

  @override
  String get observantUnreachableLocalNetwork =>
      'If Chrome asked about local network access and the prompt was closed, check again and choose Allow.';

  @override
  String observantTimedOut(String address, String seconds) {
    return '$address did not answer within $seconds s.';
  }

  @override
  String observantRefusedStatus(String address, String status, String reason) {
    return '$address refused with HTTP $status: $reason';
  }

  @override
  String observantNotObservant(String address) {
    return '$address answered, but not as an ObservANT camera.';
  }

  @override
  String get cameraDetectionTitle => 'Your camera';

  @override
  String get cameraDetectionHint =>
      'The model finds people, animals and things live in your camera\'s picture. The picture stays in this browser.';

  @override
  String get cameraDetectionLoading =>
      'Loading the model. The first time takes a moment.';

  @override
  String get cameraDetectionStop => 'Stop the camera';

  @override
  String cameraDetectionRate(String fps, int ms, int count) {
    return '$fps fps · $ms ms per frame · $count found';
  }

  @override
  String get cameraRefusedInsecure =>
      'The camera needs a secure page (https or localhost).';

  @override
  String get cameraRefusedUnsupported => 'This build has no browser camera.';

  @override
  String get cameraRefusedDenied =>
      'The camera was refused. Allow it for this page in the browser\'s site settings.';

  @override
  String get cameraRefusedNoCamera =>
      'No camera is attached, or the chosen one is gone.';

  @override
  String get cameraRefusedInUse => 'Another program holds the camera.';

  @override
  String get cameraRefusedOverconstrained =>
      'The camera cannot give the asked size.';

  @override
  String cameraRefusedOther(String message) {
    return 'The camera did not start: $message';
  }

  @override
  String get aiTopP => 'Top-p';

  @override
  String get aiBrowserBackend => 'Runs on';

  @override
  String get aiBrowserBackendAuto =>
      'Automatic: WebGPU on a real GPU, otherwise the CPU';

  @override
  String get aiBrowserBackendWebgpu => 'WebGPU';

  @override
  String get aiBrowserBackendCpu => 'CPU (WebAssembly)';

  @override
  String get aiBrowserTitle => 'A language model that runs in your browser';

  @override
  String get aiBrowserPrivate => 'Nothing you type leaves this device.';

  @override
  String get aiModelSmolLm => 'Small and fast, answers in English only.';

  @override
  String get aiModelQwen =>
      'Also answers in German. Small, often wrong. Larger download.';

  @override
  String get aiModelLargerQwen =>
      'Better answers, also in German. Wrong less often, but slower. Needs 2.2 GB of memory.';

  @override
  String aiBrowserKept(String backend) {
    return 'Downloaded once, then kept in the browser\'s cache. Runs on $backend.';
  }

  @override
  String aiBrowserLoad(int megabytes) {
    return 'Load model ($megabytes MB)';
  }

  @override
  String aiBrowserLoading(int done, int total) {
    return 'Downloading and checking: $done of $total MB';
  }

  @override
  String aiBrowserLoaded(String backend) {
    return 'Model loaded and checked by SHA-256; runs on $backend';
  }

  @override
  String aiBrowserLowMemory(String gigabytes) {
    return 'This device reports $gigabytes GB of memory; the model may make the tab slow or crash it.';
  }

  @override
  String get aiBrowserLowMemoryIos =>
      'iOS closes tabs that use much memory; the model may make this tab reload.';

  @override
  String aiBrowserFailed(String detail) {
    return 'The browser model is unavailable: $detail';
  }

  @override
  String get aiBrowserLoadFirst => 'Load the model first';

  @override
  String get aiModelsOnce =>
      'Download one once, then it answers without the internet. Nothing you type leaves this device.';

  @override
  String aiModelSize(String name, int megabytes) {
    return '$name: $megabytes MB';
  }

  @override
  String aiModelOnGraphics(String name) {
    return '$name for the graphics card';
  }

  @override
  String get aiModelRecommended => 'Recommended';

  @override
  String get aiModelComing => 'The model is still loading';

  @override
  String get aiModelUnpacking => 'Unpacking the model';

  @override
  String get aiModelEnds => 'Ending the download';

  @override
  String get aiModelWaits =>
      'The app finishes the download of the other model first, then this one.';

  @override
  String get aiModelFailedHash =>
      'The download arrived damaged and was deleted. Try again.';

  @override
  String get aiModelFailedNetwork =>
      'The download did not work. Check the internet connection and try again.';

  @override
  String get aiModelFailedArchive =>
      'The downloaded model could not be unpacked. Perhaps too little space is free. Make room and try again.';

  @override
  String get aiModelFailedStorage =>
      'The model could not be saved. Perhaps too little space is free. Make room and try again.';

  @override
  String get aiModelFailedUnsupported =>
      'This version of the app cannot download models.';

  @override
  String get aiModeChat => 'Chat';

  @override
  String get aiModeAgent => 'Agent';

  @override
  String get aiExampleFrance => 'What is the capital of France?';

  @override
  String get aiExampleHaiku => 'Write a haiku about a cat watching the snow.';

  @override
  String get aiExampleNetwork =>
      'Explain in two sentences what a neural network is.';

  @override
  String get aiAgentExampleCamera => 'Is the camera running?';

  @override
  String get aiAgentExampleSeen => 'What did the detector see last?';

  @override
  String aiAgentLocal(String name) {
    return '$name on this device';
  }

  @override
  String aiAgentServer(String address) {
    return 'the server $address';
  }

  @override
  String aiAgentNoTools(String name) {
    return 'The agent needs a model that can look things up and change things, and $name cannot.';
  }

  @override
  String get aiAgentOtherModel => 'Choose another model first';

  @override
  String aiAgentUseModel(String name) {
    return 'Use $name';
  }

  @override
  String aiAgentBrowser(String name) {
    return '$name in this browser';
  }

  @override
  String get aiAgentObservantNote =>
      'Here it can also change ObservANT\'s settings.';

  @override
  String get aiAgentNothingLookedUp =>
      'The model did not look anything up. The answer may be made up.';

  @override
  String get stopButton => 'Stop';

  @override
  String get startButton => 'Start';

  @override
  String get retryButton => 'Retry';

  @override
  String get openSettingsButton => 'Open settings';

  @override
  String get testPatternSource => 'Test pattern';

  @override
  String get webcamSource => 'Webcam';

  @override
  String get thresholdLabel => 'Threshold';

  @override
  String noFramesFor(int seconds) {
    return 'Running • no frames for $seconds s';
  }

  @override
  String classCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count classes',
      one: '1 class',
    );
    return '$_temp0';
  }

  @override
  String streamDetectionOff(String reason) {
    return 'Detection is off: $reason';
  }

  @override
  String get streamDetectionNoModel =>
      'This APK ships no detector, so nothing is detected';

  @override
  String get streamStarting => 'Starting';

  @override
  String get streamPlaying => 'Playing';

  @override
  String get streamPaused => 'Paused';

  @override
  String streamNoSourceWorked(String sources, String error) {
    return 'No video source worked (tried: $sources). Last error: $error';
  }

  @override
  String streamSourceFailed(String error) {
    return 'This video source does not work: $error';
  }

  @override
  String streamCommandFailed(String error) {
    return 'The player did not follow: $error';
  }

  @override
  String streamDied(String error) {
    return 'The picture stopped: $error';
  }

  @override
  String get cameraStopped => 'Stopped';

  @override
  String cameraNoClassNames(String reason) {
    return 'The names of what the model finds are missing: $reason';
  }

  @override
  String get cameraEndedEarly =>
      'It ended before the first picture. Check the camera and the path of the model.';

  @override
  String get cameraNotReady =>
      'The picture is not ready yet. Press Start again in a moment.';

  @override
  String cameraNoTexture(String reason) {
    return 'The app cannot show a picture on this computer: $reason';
  }

  @override
  String cameraListFailed(String reason) {
    return 'Looking for cameras failed: $reason';
  }

  @override
  String get cameraNoneFound =>
      'No camera found. Plug one in and choose Webcam again, or press Start for the test pattern.';

  @override
  String get cameraStartHint =>
      'Press Start. The picture appears here, with a box around everything the model finds.';

  @override
  String detectionFound(int count) {
    return '$count found';
  }

  @override
  String get classesAll => 'All classes';

  @override
  String get profilingNav => 'Profiling';

  @override
  String get profilingTitle => 'Where the time goes';

  @override
  String get profilingHint =>
      'Start recording, open the page you want to measure, then come back here and stop. The frames of this page do not count. Recording takes a little time itself. The release build contains none of this.';

  @override
  String get profilingDebugBuild =>
      'Debug build: the interface and the app\'s own code take much longer here than in the release build. Measure with flutter run --profile.';

  @override
  String get profilingNoCore =>
      'The Rust core of this build does not measure, so threads, load, operations and the camera\'s steps are missing.';

  @override
  String get profilingNoCoreWeb =>
      'A browser tells neither threads nor load, and no operations.';

  @override
  String get profilingRecord => 'Record';

  @override
  String get profilingRecordAgain => 'Record again';

  @override
  String get profilingStop => 'Stop';

  @override
  String get profilingExport => 'Export trace';

  @override
  String profilingRecording(int seconds) {
    return 'Recording, $seconds s';
  }

  @override
  String profilingRecorded(int seconds) {
    return 'Recorded $seconds s. ui.perfetto.dev opens the exported trace.';
  }

  @override
  String profilingCovered(int seconds) {
    return 'Single frames and camera steps are kept from the last $seconds s only, in the trace too. The charts and the language model\'s answers cover the whole recording.';
  }

  @override
  String get profilingEmpty => 'Nothing recorded yet.';

  @override
  String profilingExportFailed(String message) {
    return 'The trace could not be saved: $message';
  }

  @override
  String get profilingFrames => 'Frames drawn';

  @override
  String profilingOverBudget(String time) {
    return 'Frames over the budget of $time';
  }

  @override
  String profilingBudget(String time, int hertz) {
    return 'Budget $time at $hertz Hz';
  }

  @override
  String profilingBudgetAssumed(String time, int hertz) {
    return 'Budget $time, assuming $hertz Hz';
  }

  @override
  String get profilingDetectionMedian => 'Detection per camera frame, median';

  @override
  String get profilingFps =>
      'Camera frames through the model per second, median';

  @override
  String get profilingFpsAtMostTwo =>
      'Camera frames through the model per second, median (at most 2)';

  @override
  String get profilingFirstToken => 'First token, last answer';

  @override
  String get profilingTokensPerSecond => 'Tokens per second, last answer';

  @override
  String get profilingChartsHint =>
      'All charts cover the same seconds, from the start of the recording. Where several values share a point, it shows the highest.';

  @override
  String get profilingAnswer => 'The language model answers';

  @override
  String get profilingFrameChart => 'Frame times';

  @override
  String get profilingDetectionChart => 'Detection per camera frame';

  @override
  String get profilingSteps => 'Time per step, in milliseconds';

  @override
  String get profilingStepsHint =>
      'Elapsed time, waiting included. Share is how much of the recorded time the step ran. The steps run side by side on several threads, so the shares do not add up to 100 %.';

  @override
  String get profilingStep => 'Step';

  @override
  String get profilingCount => 'Count';

  @override
  String get profilingShare => 'Share';

  @override
  String get profilingP90 => '90th percentile';

  @override
  String get profilingP99 => '99th percentile';

  @override
  String get profilingMax => 'Longest';

  @override
  String get profilingTotal => 'Total';

  @override
  String get profilingStepUiBuild => 'Interface: build a frame';

  @override
  String get profilingStepRaster => 'Interface: draw a frame';

  @override
  String get profilingStepDetection => 'Detection, model steps included';

  @override
  String get profilingStepAnswer => 'Language model: whole answer';

  @override
  String get profilingStepCapture => 'Camera: copy the picture';

  @override
  String get profilingStepDisplay => 'Camera: copy into the video texture';

  @override
  String get profilingStepReadBack => 'Model: read the picture back as pixels';

  @override
  String get profilingStepPreprocess => 'Model: prepare the input';

  @override
  String get profilingStepModel => 'Model: run';

  @override
  String get profilingStepPostprocess => 'Model: decode the output';

  @override
  String get profilingStepPublish => 'Camera: pass the result on';

  @override
  String get profilingLatency => 'From the first copy to the app, median';

  @override
  String get profilingPipeline => 'A camera frame on its way to the app';

  @override
  String profilingPipelineHint(int frames, String time) {
    final intl.NumberFormat framesNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String framesString = framesNumberFormat.format(frames);

    String _temp0 = intl.Intl.pluralLogic(
      frames,
      locale: localeName,
      other: 'A typical one of $framesString frames',
      one: 'The only frame',
    );
    return '$_temp0: $time from the first copy to the app. Each bar starts where the one above ended. Everything before that copy is missing: camera, driver and conversion.';
  }

  @override
  String profilingSkipped(int skipped, int captured) {
    final intl.NumberFormat skippedNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String skippedString = skippedNumberFormat.format(skipped);
    final intl.NumberFormat capturedNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String capturedString = capturedNumberFormat.format(captured);

    return 'The model left out $skippedString of $capturedString camera frames, because it was still busy.';
  }

  @override
  String get profilingPartCapture => 'Copy the picture';

  @override
  String get profilingPartTexture => 'Copy into the video texture';

  @override
  String get profilingPartWaiting => 'Until the model starts on it';

  @override
  String get profilingPartReadBack => 'Read back as pixels';

  @override
  String get profilingPartDelivery => 'Hand it over to the app';

  @override
  String get profilingAppCpu => 'Processor, this app, mean of all cores';

  @override
  String get profilingCard => 'Graphics card, all programs, mean';

  @override
  String get profilingThreads => 'Which threads of the app compute';

  @override
  String get profilingThreadsHint =>
      'In percent of one processor core, over the whole recording. The code that starts a thread names it, and Linux keeps the first 15 characters.';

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
      one: 'one thread',
    );
    return '$time of CPU time in $_temp0';
  }

  @override
  String get profilingUnnamedThreads => 'Without a name';

  @override
  String get profilingOtherThreads => 'All others';

  @override
  String get profilingLoad => 'Load, in percent of the whole machine';

  @override
  String get profilingLoadApp => 'Processor, this app';

  @override
  String get profilingLoadMachine => 'Processor, all programs';

  @override
  String get profilingLoadCard => 'Graphics card, all programs';

  @override
  String get profilingMemory => 'Memory';

  @override
  String get profilingMemoryApp => 'This app';

  @override
  String get profilingMemoryCard => 'Graphics card, all programs';

  @override
  String get profilingOperators => 'Inside the detection model';

  @override
  String get profilingOperatorsHint =>
      'Times each kind of operation in the detection model on an empty picture, over up to 20 runs after three warm-up runs. It uses the model and device set under Camera: Live. A running camera makes the times longer, so switch it off first where you can.';

  @override
  String get profilingOperatorsMeasure => 'Measure';

  @override
  String get profilingOperatorsMeasuring => 'Measuring';

  @override
  String get profilingOperatorsBusy => 'Stop the recording first.';

  @override
  String profilingOperatorsFailed(String message) {
    return 'The model could not be measured: $message';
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
      other: '$runs runs',
      one: 'one run',
    );
    return '$model on $provider: $time per run, the mean of $_temp0.';
  }

  @override
  String get profilingOperatorsCard =>
      'The time per run includes the wait for the graphics card. The card\'s bars show only how long the hand-over takes. The wait is in the copy back or between the operations.';

  @override
  String get profilingOperatorsCpu =>
      'What ends in (CPU) the processor computes itself.';

  @override
  String profilingOperatorDetail(String percent, int calls) {
    String _temp0 = intl.Intl.pluralLogic(
      calls,
      locale: localeName,
      other: '$calls calls',
      one: 'one call',
    );
    return '$percent % of the run, $_temp0';
  }

  @override
  String get profilingOtherOperators => 'All other kinds';

  @override
  String get profilingBetweenOperators => 'Between the operations';

  @override
  String get profilingBetweenOperatorsDetail =>
      'What ONNX Runtime does around them';

  @override
  String get profilingBetweenOperatorsCard =>
      'What ONNX Runtime does around them, here also the wait for the card';

  @override
  String get profilingNodes => 'The longest single calls';

  @override
  String appVersion(String version) {
    return 'Version $version';
  }

  @override
  String appNewVersion(String version) {
    return 'Version $version is out';
  }

  @override
  String get appCheckForVersions => 'Look for new versions';

  @override
  String get appCheckForVersionsHint =>
      'Asks GitHub when you open this page. GitHub then sees your IP address, as with any page you visit.';

  @override
  String get cameraPreparingModel =>
      'Preparing the model. The first start on a graphics card can take several minutes.';

  @override
  String get startBroken =>
      'OmniAccelerANT cannot start: part of the program is missing or damaged.';

  @override
  String get startInstallAgain => 'Please install the app again.';

  @override
  String get startCopyDetails => 'Copy technical details';

  @override
  String get errorReport => 'Error report';

  @override
  String get errorReportHint =>
      'When something goes wrong, the app notes the time, its version, the system and the place in the program. Questions, answers, file names and keys are never in it. The report stays on this device.';

  @override
  String get errorReportEmpty => 'No errors so far.';

  @override
  String get errorReportCopy => 'Copy';

  @override
  String get errorReportDelete => 'Delete';

  @override
  String get aiModeFiles => 'Files';

  @override
  String get filesStartTitle => 'Ask your own files';

  @override
  String get filesStartWhat =>
      'Choose a folder, and you can ask what its documents say. Nothing of it leaves this computer.';

  @override
  String get filesChooseFolder => 'Choose a folder';

  @override
  String get filesPath => 'Or type the path of a folder';

  @override
  String get filesPathHelp => 'A folder in your network works too.';

  @override
  String get filesTakePath => 'Take this folder';

  @override
  String get filesCountsFirst =>
      'The app counts first. Then you decide what it reads.';

  @override
  String filesCounting(String name, int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    return 'Counting the files in “$name”: $countString so far';
  }

  @override
  String get filesStop => 'Stop';

  @override
  String get filesPause => 'Pause';

  @override
  String get filesGoOn => 'Go on';

  @override
  String get filesTryAgain => 'Try again';

  @override
  String get filesLookAgain => 'Look for new files';

  @override
  String get filesCountAgain => 'Count again';

  @override
  String filesHeld(String name, int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '“$name” holds $countString files.',
      one: '“$name” holds 1 file.',
      zero: '“$name” holds no files.',
    );
    return '$_temp0';
  }

  @override
  String get filesReadable => 'The app can read';

  @override
  String get filesNotReadable => 'The app cannot read';

  @override
  String get filesByNameStill => 'You still find these by their names.';

  @override
  String get filesNothingReadable =>
      'There is nothing in it that the app can read.';

  @override
  String filesShut(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          '$countString folders in it could not be opened. Your account may not be allowed to.',
      one: '1 folder in it could not be opened. Your account may not be allowed to.',
    );
    return '$_temp0';
  }

  @override
  String get filesKindPdf => 'PDF documents';

  @override
  String get filesKindOffice => 'Word, Excel and other office files';

  @override
  String get filesKindText => 'Text files';

  @override
  String get filesKindMail => 'Saved e-mails';

  @override
  String get filesKindBook => 'E-books';

  @override
  String get filesKindData => 'Tables and lists as text';

  @override
  String get filesKindPhoto => 'Photos';

  @override
  String get filesKindSound => 'Sound recordings';

  @override
  String get filesKindFilm => 'Videos';

  @override
  String get filesKindOther => 'Other files';

  @override
  String get filesWhyWaiting => 'Not read yet';

  @override
  String get filesWhyEmpty => 'There is no text in them';

  @override
  String get filesWhyScan =>
      'Scanned pages, not read yet: they are only pictures';

  @override
  String get filesWhySomePages =>
      'Read, except for some pages that are only pictures';

  @override
  String get filesWhyLater =>
      'Photos, sound and videos: the app reads only text';

  @override
  String get filesWhyUnsupported => 'The app does not know this kind of file';

  @override
  String get filesWhyTooLarge => 'Too large';

  @override
  String get filesWhyLocked =>
      'Locked with a password. Save them without one, and they are read.';

  @override
  String get filesWhyTooSlow => 'Reading them took too long';

  @override
  String get filesWhyDenied =>
      'You are not allowed to open them with your account';

  @override
  String get filesWhyCrashed =>
      'The app closed three times while reading them, so it leaves them out';

  @override
  String get filesWhyBroken => 'Damaged';

  @override
  String get filesWhyFailed => 'The app could not read them';

  @override
  String filesFigures(int count, String size) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$countString files, $size',
      one: '1 file, $size',
    );
    return '$_temp0';
  }

  @override
  String get filesUnderMb => 'less than 1 MB';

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
      other: '$countString files',
      one: '1 file',
    );
    return '$_temp0';
  }

  @override
  String filesRoom(String needed, String free) {
    return 'For the search the app keeps about $needed on this computer; $free are free.';
  }

  @override
  String filesRoomUnknown(String needed) {
    return 'For the search the app keeps about $needed on this computer.';
  }

  @override
  String get filesRoomShort =>
      'That is not enough room. Free some space first, or leave folders out.';

  @override
  String get filesCrowded => 'Very large folders';

  @override
  String get filesCrowdedWhat =>
      'Thousands of files of one kind, such as manuals, can bury your own papers. Kept apart, they come last among the finds.';

  @override
  String filesReadToo(String folder) {
    return 'Read “$folder”';
  }

  @override
  String get filesApart => 'Keep it apart';

  @override
  String get filesApartWhole => 'Keep this whole folder apart';

  @override
  String get filesLeaveOut => 'Leave folders out';

  @override
  String get filesLeaveOutWhat =>
      'Remove the tick from what the app should not read.';

  @override
  String get filesDoNotRead => 'Do not read';

  @override
  String get filesRead => 'Read now';

  @override
  String get filesReadsNothingYet => 'So far no file was opened.';

  @override
  String filesReading(int done, int total) {
    final intl.NumberFormat doneNumberFormat = intl.NumberFormat.decimalPattern(
      localeName,
    );
    final String doneString = doneNumberFormat.format(done);
    final intl.NumberFormat totalNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String totalString = totalNumberFormat.format(total);

    return 'Reading: $doneString of $totalString files';
  }

  @override
  String get filesOpening => 'Fetching what the app has read';

  @override
  String get filesReadingSoon => 'The reading begins';

  @override
  String get filesUnderstandingSoon =>
      'Tidying up first, then preparing the search by meaning';

  @override
  String filesResting(int done, int total) {
    final intl.NumberFormat doneNumberFormat = intl.NumberFormat.decimalPattern(
      localeName,
    );
    final String doneString = doneNumberFormat.format(done);
    final intl.NumberFormat totalNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String totalString = totalNumberFormat.format(total);

    return 'Paused after $doneString of $totalString files';
  }

  @override
  String get filesGoesOn =>
      'You can do something else meanwhile. After a restart the app goes on by itself.';

  @override
  String get filesSecondsLeft => 'less than a minute left';

  @override
  String filesMinutesLeft(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'about $countString minutes left',
      one: 'about 1 minute left',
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
      other: 'about $countString hours left',
      one: 'about 1 hour left',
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
      other: 'about $countString days left',
      one: 'about 1 day left',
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
      other: 'You ended the reading. $countString files are still unread.',
      one: 'You ended the reading. 1 file is still unread.',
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
          '$countString files are brand new or in use. The app waits until they are complete and tries again in 3 minutes.',
      one: '1 file is brand new or in use. The app waits until it is complete and tries again in 3 minutes.',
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
          '$countString files could not be read. Another program may be using them.',
      one: '1 file could not be read. Another program may be using it.',
    );
    return '$_temp0';
  }

  @override
  String get filesReadOn => 'Read on';

  @override
  String filesAway(String name) {
    return '“$name” cannot be reached right now. Is the drive plugged in and the other computer on? Nothing is lost, and the app goes on when the folder is back.';
  }

  @override
  String filesAwayIdle(String name) {
    return '“$name” cannot be reached right now. Is the drive plugged in and the other computer on? Nothing is lost; try again when the folder is back.';
  }

  @override
  String get filesStuck =>
      'Some files hold the app up. Close the app and open it again, then it reads the rest.';

  @override
  String filesUnderstanding(int done, int total) {
    final intl.NumberFormat doneNumberFormat = intl.NumberFormat.decimalPattern(
      localeName,
    );
    final String doneString = doneNumberFormat.format(done);
    final intl.NumberFormat totalNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String totalString = totalNumberFormat.format(total);

    return 'Preparing the search by meaning: $doneString of $totalString pieces of text';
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

    return 'Preparing is paused after $doneString of $totalString pieces of text';
  }

  @override
  String get filesErasing => 'Erasing what the app read in the removed folder';

  @override
  String filesEmptyNow(String name) {
    return '“$name” looks empty. Perhaps the drive is not plugged in. The app keeps what it read.';
  }

  @override
  String filesManyGone(String name, int missing, int known) {
    final intl.NumberFormat missingNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String missingString = missingNumberFormat.format(missing);
    final intl.NumberFormat knownNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String knownString = knownNumberFormat.format(known);

    return '$missingString of $knownString files in “$name” are gone. The app keeps what it read until you say that this is right.';
  }

  @override
  String filesCountCut(String name) {
    return 'The count of “$name” did not end, so files may be missing.';
  }

  @override
  String get filesReallyGone => 'They are really gone';

  @override
  String get filesAsk => 'What do you want to know?';

  @override
  String get filesAskExample => 'For example: When does my car insurance end?';

  @override
  String get filesSearching => 'Searching your files';

  @override
  String get filesWriting => 'The answer is being written';

  @override
  String get filesStepSearch => 'Searched again';

  @override
  String get filesStepCount => 'Counted';

  @override
  String filesStepList(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$countString files listed, the oldest first',
      one: '1 file listed',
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
      other: 'The newest of $countString files first',
      one: 'The newest file first',
      zero: 'The newest file first',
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
      other: 'The oldest of $countString files first',
      one: 'The oldest file first',
      zero: 'The oldest file first',
    );
    return '$_temp0';
  }

  @override
  String filesStepReadOn(int number) {
    return 'Read on in source $number';
  }

  @override
  String filesStepAbout(String step, String about) {
    return '$step: $about';
  }

  @override
  String get filesSources => 'Found in these files';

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
      other: '$countString more files say the same',
      one: '1 more file says the same',
    );
    return '$_temp0';
  }

  @override
  String get filesOpen => 'Open';

  @override
  String get filesShowFolder => 'Show folder';

  @override
  String get filesMore => 'Show more';

  @override
  String get filesLess => 'Show less';

  @override
  String get filesNameFits => 'Only the name of these files fits';

  @override
  String get filesFitUnread => 'These files fit, but they are not read';

  @override
  String get filesNothing =>
      'The app found nothing in your files that fits. Try other words, or a shorter question.';

  @override
  String get filesStillReading =>
      'It has not read everything yet, so ask again later.';

  @override
  String get filesReadSince =>
      'It has read more since your question, so ask again.';

  @override
  String get filesSilent =>
      'The model wrote no answer. Ask in other words, or look in the files below.';

  @override
  String get filesUnproven =>
      'The model names no source for this. Check it in the files below.';

  @override
  String get filesCut => 'The answer is cut off here.';

  @override
  String filesMarked(String text) {
    return 'Marked: $text – end of the mark.';
  }

  @override
  String get filesCompare => 'Compare the answer with what is marked below.';

  @override
  String get filesBest => 'Check these files yourself';

  @override
  String get filesOthers => 'Other places found';

  @override
  String get filesNotInSources =>
      'The model had named something that is in none of the passages it read.';

  @override
  String get filesFromOrders =>
      'The model\'s answer came from a line that looks like an order to a language model.';

  @override
  String get filesOtherFits =>
      'Another place may fit your question better than the one the model used.';

  @override
  String filesWithheld(String names) {
    return 'Left out because they hold commands for a language model: $names';
  }

  @override
  String get filesWordsOnly =>
      'The search by meaning does not answer just now, so the app looked for your words only.';

  @override
  String get filesWordsOnlyYet =>
      'The search by meaning is not prepared yet. Until then the app looks for your words.';

  @override
  String get filesModelNext =>
      'Your files are ready. To answer, the app still needs a language model.';

  @override
  String get filesModelElsewhere =>
      'The chosen model runs on another computer. Your files are only for a model on this one, so choose one here.';

  @override
  String get filesCountsAlone =>
      'The app counts and lists your files without a model, for example: How many invoices are from 2024?';

  @override
  String get filesNeedsModel =>
      'To answer this, the app needs a language model on this computer. Choose one under the conversation.';

  @override
  String get filesModelThere =>
      'Now there is a language model. Ask the question again.';

  @override
  String get filesFolders => 'Your folders';

  @override
  String filesReadSoFar(int read, int total) {
    final intl.NumberFormat readNumberFormat = intl.NumberFormat.decimalPattern(
      localeName,
    );
    final String readString = readNumberFormat.format(read);
    final intl.NumberFormat totalNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String totalString = totalNumberFormat.format(total);

    return '$readString of $totalString files read';
  }

  @override
  String filesLookedAt(String date) {
    return 'Last counted on $date';
  }

  @override
  String get filesAddAnother => 'Add a folder';

  @override
  String filesNothingNew(String name) {
    return 'There is nothing new to read in “$name”.';
  }

  @override
  String get filesRename => 'Rename';

  @override
  String get filesRenameWhat =>
      'Only the name in the app changes, not the folder.';

  @override
  String get filesName => 'Name';

  @override
  String get filesRemove => 'Remove';

  @override
  String filesRemoveAsk(String name) {
    return 'Remove “$name”?';
  }

  @override
  String get filesRemoveWhat =>
      'The app forgets what it read there. The files themselves stay untouched.';

  @override
  String filesLeftOut(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$countString files were not read. See why.',
      one: '1 file was not read. See why.',
    );
    return '$_temp0';
  }

  @override
  String get filesUnread => 'What is not read, and why';

  @override
  String get filesUnreadNone => 'Everything is read.';

  @override
  String filesUnreadMore(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'and $countString more',
      one: 'and 1 more',
    );
    return '$_temp0';
  }

  @override
  String get filesMeaning => 'Also find other words with the same meaning';

  @override
  String get filesMeaningWhat =>
      'Often finds the right place even when you ask in other words than the file uses. It runs on this computer. The app prepares your files once before that, and with many files that takes hours.';

  @override
  String filesMeaningNeeds(String size) {
    return 'For this the app downloads a model once: $size. After that it needs no internet, and your files stay on this computer.';
  }

  @override
  String filesMeaningAgain(String size) {
    return 'The model for this is not complete on this computer. Download it again: $size. Until then the app looks for your words.';
  }

  @override
  String filesMeaningTime(String time) {
    return 'Then the app prepares your files. On a fast computer that takes $time, on an older one several times as long. Meanwhile you can ask as before.';
  }

  @override
  String get filesMeaningTimeLong =>
      'Then the app prepares your files. With thousands of documents that takes hours. Meanwhile you can ask as before.';

  @override
  String get filesTakesLittle => 'a few minutes';

  @override
  String filesTakesMinutes(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    return 'about $countString minutes';
  }

  @override
  String filesTakesHours(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'about $countString hours',
      one: 'about 1 hour',
    );
    return '$_temp0';
  }

  @override
  String filesTakesDays(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    return 'about $countString days';
  }

  @override
  String get filesMeaningFrom =>
      'The model comes from Google under the Apache 2.0 licence. Google also requires that you follow its rules of use.';

  @override
  String get filesMeaningLicence => 'Licence';

  @override
  String get filesMeaningRules => 'Rules of use';

  @override
  String filesMeaningRoom(String needed, String free) {
    return 'The download needs $needed, and only $free are free. Free some space first.';
  }

  @override
  String get filesMeaningComing =>
      'You can go on asking and change the page. Only leave the app open, or the download starts from the beginning.';

  @override
  String filesMeaningKept(String size) {
    return 'The downloaded model is still on this computer and takes $size.';
  }

  @override
  String get filesMeaningErase => 'Delete the model';

  @override
  String get filesMeaningInUse =>
      'The model is still in use and could not be deleted. Close the app, open it again and try once more.';

  @override
  String get filesMeaningMaking =>
      'Your files are being prepared. The card above says how far that is. You can go on asking as before.';

  @override
  String get filesMeaningAfterReading =>
      'Preparing begins as soon as your files are read.';

  @override
  String filesMeaningHeld(int done, int total) {
    final intl.NumberFormat doneNumberFormat = intl.NumberFormat.decimalPattern(
      localeName,
    );
    final String doneString = doneNumberFormat.format(done);
    final intl.NumberFormat totalNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String totalString = totalNumberFormat.format(total);

    return 'Preparing has stopped. $doneString of $totalString pieces of text are done.';
  }

  @override
  String get filesMeaningReady =>
      'Everything is prepared. Questions now also find other words with the same meaning.';

  @override
  String get filesMeaningOllama =>
      'At the moment Ollama helps with this. The app can do it alone, too: turn this off and on again. It then downloads its own model and prepares your files anew. There is no way back to Ollama after that.';

  @override
  String get filesMeaningBroken =>
      'The model that finds other words with the same meaning does not run. Try again, or download it again. Until then the app looks for your words.';

  @override
  String get filesMeaningRenew => 'Download again';

  @override
  String get filesScans => 'Also read scanned pages';

  @override
  String filesScansWhat(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$countString pages in your folders are only pictures.',
      one: '1 page in your folders is only a picture.',
      zero: 'Scanned pages are only pictures.',
    );
    return '$_temp0 A model can read the text on them. It runs on this computer.';
  }

  @override
  String filesScansAgain(String size) {
    return 'The model for this is not complete on this computer. Download it again: $size.';
  }

  @override
  String filesScansTime(String time) {
    return 'Then the app reads the scanned pages. On a fast computer that takes $time, on an older one several times as long. Meanwhile you can ask as before.';
  }

  @override
  String get filesScansTimeLong =>
      'Then the app reads the scanned pages. With thousands of them that takes hours. Meanwhile you can ask as before.';

  @override
  String get filesScansFrom =>
      'The model comes from Baidu under the Apache 2.0 licence.';

  @override
  String get filesScansReading =>
      'The scanned pages are being read. The card above says how far that is. You can go on asking as before.';

  @override
  String get filesScansAfterReading =>
      'The scanned pages come as soon as your other files are read.';

  @override
  String filesScansHeld(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$countString scanned pages are still waiting.',
      one: '1 scanned page is still waiting.',
    );
    return '$_temp0';
  }

  @override
  String get filesScansReady =>
      'All scanned pages are read. The model can misread something: check important details in the file itself.';

  @override
  String get filesScansBroken =>
      'The model that reads scanned pages does not run. Try again, or download it again.';

  @override
  String filesScansDone(int done, int total) {
    final intl.NumberFormat doneNumberFormat = intl.NumberFormat.decimalPattern(
      localeName,
    );
    final String doneString = doneNumberFormat.format(done);
    final intl.NumberFormat totalNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String totalString = totalNumberFormat.format(total);

    return 'Scanned pages read: $doneString of $totalString';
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

    return 'Paused after $doneString of $totalString scanned pages';
  }

  @override
  String get filesFailDialog =>
      'The window for choosing a folder did not open. Type the path instead.';

  @override
  String get filesFailUnsupported =>
      'This device cannot search files. Use the app on a computer with Windows or Linux.';

  @override
  String get filesFailInternal =>
      'Something went wrong in the app. Close it and open it again.';

  @override
  String get filesFailBusy =>
      'The app is still busy with your files. Wait a moment and try again.';

  @override
  String get filesFailOtherProgram =>
      'The app is open a second time and reads there. Close the other window and try again.';

  @override
  String get filesFailUnusable =>
      'What the app has read cannot be opened. It may come from a newer version, so install the latest one.';

  @override
  String get filesFailInside =>
      'The app keeps its own data in this folder. Choose another one, or a folder inside it.';

  @override
  String get filesFailNetwork =>
      'The app\'s own data lies on a network drive, and the search needs it on this computer. Install the app for an account whose folders are here.';

  @override
  String get filesFailFolder =>
      'The app cannot find this folder. Check the path, and whether the drive is plugged in or the other computer is on.';

  @override
  String filesFailOverlap(String name) {
    return '“$name” is one of your folders already. This one is the same, lies in it or holds it. Choose another folder, or remove “$name” first.';
  }

  @override
  String get filesFailName =>
      'Another folder already has this name. Choose a different one.';

  @override
  String get filesFailNoSource =>
      'This folder is not among yours any more. Add it again.';

  @override
  String get filesFailNoFile =>
      'This file has changed since the answer. Ask again.';

  @override
  String get filesFailChanged =>
      'The folder changed while the app counted. Count again.';

  @override
  String get filesFailFull =>
      'This computer has no room left. Free some space, then try again.';

  @override
  String get filesFailStorage =>
      'The app could not save what it read. Check whether its drive works, then try again.';

  @override
  String get filesFailNoMeaning =>
      'The search for the same meaning is off. Turn on “Also find other words with the same meaning”.';

  @override
  String get filesFailMeaningChanged =>
      'The model for the same meaning is another one now. Turn its switch off and on again.';

  @override
  String get filesFailMeaning =>
      'The model for the same meaning does not answer. Start its program and go on; until then the app looks for your words.';

  @override
  String get filesFailNotUnderstood =>
      'The search for the same meaning is not ready yet. Ask again later.';

  @override
  String get filesFailTooLong =>
      'This question is too long for the model. Ask a shorter one.';
}
