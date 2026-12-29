// ignore_for_file: deprecated_member_use

// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for English (`en`).
class AppLocalizationsEn extends AppLocalizations {
  AppLocalizationsEn([String locale = 'en']) : super(locale);

  @override
  String get aboutme => 'About me';

  @override
  String get aboutMeBlog => 'Read my blog';

  @override
  String get imageDetectionNativeHint =>
      'Choose an image file. It stays on this device: the Rust core detects here.';

  @override
  String get imageDetectionFileType => 'Images';

  @override
  String imageDetectionNativeSummary(int count, String time) {
    return '$count found in $time by the Rust core';
  }

  @override
  String imageDetectionFailed(String message) {
    return 'Detection failed: $message';
  }

  @override
  String get speechToTextHint =>
      'Record a short clip from the microphone. The Rust core transcribes it here, and the clip is deleted afterwards.';

  @override
  String get speechToTextRecord => 'Record';

  @override
  String get speechToTextStop => 'Stop and transcribe';

  @override
  String get speechToTextRecording => 'Recording… speak now';

  @override
  String get speechToTextTranscribing => 'Transcribing…';

  @override
  String get speechToTextTranscript => 'Transcript';

  @override
  String get speechToTextEmpty => 'No speech was recognised.';

  @override
  String get speechToTextNoMicrophone => 'No microphone is available.';

  @override
  String speechToTextFailed(String message) {
    return 'Speech to text failed: $message';
  }

  @override
  String get imageDetectionHint =>
      'Pick an image or drop one on the page. It stays in this browser: the model runs here.';

  @override
  String get imageDetectionPick => 'Pick an image';

  @override
  String get imageDetectionExample => 'Try an example';

  @override
  String get imageDetectionDetecting => 'Detecting…';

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
  String imageDetectionNothing(double threshold) {
    return 'Nothing found at $threshold or more.';
  }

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
  String get inferenceDetails => 'Technical details';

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
  String get cameraNav => 'Camera';

  @override
  String get cameraModeLive => 'Live';

  @override
  String get cameraModePhoto => 'Photo';

  @override
  String get cameraModeSettings => 'Settings';

  @override
  String get detectionDevice => 'Device';

  @override
  String get devicesNav => 'Devices';

  @override
  String get deviceTitle => 'ESP32-S3 board';

  @override
  String get deviceIntro =>
      'A small board on a USB port. It reports its state here, and you can switch its LED.';

  @override
  String get deviceIntroCamera =>
      'Whenever the camera detects something, the LED flashes.';

  @override
  String get deviceDesktopOnly =>
      'The link to the board is built for the desktop app on Linux and Windows. This build has no serial port.';

  @override
  String get deviceFailed => 'There is a problem with the board.';

  @override
  String get devicePort => 'Serial port';

  @override
  String get devicePortNone => 'No serial port found';

  @override
  String get devicePortSelect => 'Select a port';

  @override
  String get devicePortRescan => 'Rescan serial ports';

  @override
  String get devicePortHint =>
      'Attach the board with its USB port and rescan. It appears as a serial device from Espressif.';

  @override
  String devicePortCount(int boards, int ports) {
    String _temp0 = intl.Intl.pluralLogic(
      boards,
      locale: localeName,
      other: '$boards Espressif boards',
      one: '1 Espressif board',
      zero: 'No Espressif board',
    );
    String _temp1 = intl.Intl.pluralLogic(
      ports,
      locale: localeName,
      other: '$ports serial ports',
      one: '1 serial port',
    );
    return '$_temp0 on $_temp1';
  }

  @override
  String get deviceConnect => 'Connect';

  @override
  String get deviceDisconnect => 'Disconnect';

  @override
  String get deviceConnected => 'Connected';

  @override
  String get deviceConnecting => 'Connecting…';

  @override
  String get deviceDisconnected => 'Disconnected';

  @override
  String get deviceError => 'Error';

  @override
  String get deviceUptime => 'Uptime';

  @override
  String get deviceFreeHeap => 'Free heap';

  @override
  String get deviceTemperature => 'Chip temperature';

  @override
  String get deviceBootButton => 'BOOT button';

  @override
  String get deviceButtonDown => 'held down';

  @override
  String get deviceButtonUp => 'released';

  @override
  String get deviceDetections => 'Latest detections';

  @override
  String get deviceCamera => 'On-device camera';

  @override
  String get deviceCameraNothing => 'no hits yet';

  @override
  String deviceCameraHits(int count, int percent) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count hits',
      one: '1 hit',
    );
    return '$_temp0, $percent %';
  }

  @override
  String devicePing(String id) {
    return 'Ping (last id $id)';
  }

  @override
  String get deviceLedNote =>
      'The board shows any colour as on and black as off. A detection flashes the LED for 120 to 300 ms.';

  @override
  String get deviceWebSerialMissing =>
      'This browser has no Web Serial. Open the page in Chromium, Chrome or Edge, over HTTPS or on localhost; Firefox and Safari cannot reach the board.';

  @override
  String get deviceWebSerialAdd => 'Add a board';

  @override
  String get deviceWebSerialHint =>
      'Add the board: the browser asks which serial port this page may open.';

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
  String get cameraResolution => 'Resolution';

  @override
  String get cameraFrameRate => 'Frame rate';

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
  String get cameraDetection => 'Detection';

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
  String get assistantNav => 'Assistant';

  @override
  String get aiSettings => 'Model and settings';

  @override
  String get aiWhoAnswers => 'Who should answer in Chat and Agent?';

  @override
  String get aiSourceEndpoint => 'A server';

  @override
  String get aiSourceLocal => 'This device';

  @override
  String get aiLocalUnavailable =>
      'No language model runs on this device yet, so a server has to answer.';

  @override
  String get aiServerAsk =>
      'Enter the address of the server that should answer you.';

  @override
  String get aiServerAddress => 'Address of the server';

  @override
  String get aiServerModel => 'Name of the model on it';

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
  String get aiProvider => 'Execution provider';

  @override
  String get aiBaseUrl => 'Base URL (without /v1)';

  @override
  String get aiModel => 'Model';

  @override
  String get aiApiKey => 'API key';

  @override
  String get aiSystemPrompt => 'System prompt';

  @override
  String get aiMaxTokens => 'Maximum new tokens';

  @override
  String get aiTemperature => 'Temperature';

  @override
  String get aiSeed => 'Seed (empty: a fresh answer each time)';

  @override
  String get aiJsonSchema => 'JSON schema for the answer (empty: free text)';

  @override
  String get aiStop => 'Stop strings, one per line';

  @override
  String get aiClear => 'New conversation';

  @override
  String aiError(String detail) {
    return 'The model failed: $detail';
  }

  @override
  String get aiErrorModelLoad =>
      'The model could not be loaded; check the model folder.';

  @override
  String get aiErrorPagePart =>
      'A part of this page did not load; ask again, or reload the page.';

  @override
  String get aiErrorLibrary =>
      'This build cannot run a model itself; use an endpoint.';

  @override
  String get aiErrorProvider =>
      'The chosen device is not available here; pick CPU.';

  @override
  String get aiErrorEndpoint =>
      'The server did not answer properly; check its address and that it runs.';

  @override
  String get aiErrorTimedOut =>
      'The server took too long to answer; try again, or a shorter question.';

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
  String get aiErrorGeneration =>
      'The model stopped with an error while answering.';

  @override
  String get aiErrorStreamLine =>
      'The server sent a part of its answer that is too large.';

  @override
  String get aiErrorJsonSchema =>
      'This model build cannot keep to a JSON schema; leave the schema empty.';

  @override
  String get aiErrorEmbeddings => 'This model cannot make embeddings.';

  @override
  String get aiErrorInvalid => 'The request was refused; check the settings.';

  @override
  String get aiErrorContextLength =>
      'The conversation is too long for the model; clear it or allow fewer new tokens.';

  @override
  String get aiErrorNoAnswer =>
      'The model gave no answer; ask again or put the question differently.';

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
  String get cameraDetectionStart => 'Detect on my camera';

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
  String get aiAdvanced => 'Advanced';

  @override
  String get aiTopK => 'Top-k (0 keeps every token)';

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
      'Also answers in German and works for the agent, but is a larger download.';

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
  String get aiBrowserExamples => 'Try one:';

  @override
  String get aiModelsTitle => 'Language models on this device';

  @override
  String get aiModelsNote =>
      'Download one once, then it answers without the internet. Nothing you type leaves this device.';

  @override
  String aiModelSize(String name, int megabytes) {
    return '$name: $megabytes MB';
  }

  @override
  String aiModelSizeUnknown(String name) {
    return '$name: size not known yet';
  }

  @override
  String aiModelOnGraphics(String name) {
    return '$name for the graphics card';
  }

  @override
  String get aiModelDownload => 'Download';

  @override
  String get aiModelUse => 'Use';

  @override
  String get aiModelInUse => 'In use';

  @override
  String get aiModelCancel => 'Cancel download';

  @override
  String aiModelDownloading(int done, String total) {
    return 'Downloading and checking: $done of $total MB';
  }

  @override
  String get aiModelNone => 'Download a model first';

  @override
  String aiModelFailedHash(String detail) {
    return 'The download failed its SHA-256 check and was deleted: $detail';
  }

  @override
  String aiModelFailedNetwork(String detail) {
    return 'The download failed: $detail';
  }

  @override
  String aiModelFailedArchive(String detail) {
    return 'The model archive was refused: $detail';
  }

  @override
  String aiModelFailedStorage(String detail) {
    return 'The model could not be saved: $detail';
  }

  @override
  String get aiModelFailedCancelled =>
      'The download was cancelled; nothing was kept.';

  @override
  String aiModelFailedUnsupported(String detail) {
    return 'This build cannot download models: $detail';
  }

  @override
  String get aiModeChat => 'Chat';

  @override
  String get aiModeAgent => 'Agent';

  @override
  String get aiModeDictation => 'Dictation';

  @override
  String get aiAgentNote =>
      'The agent reads the status of the camera, the detection and the board. It asks before every change.';

  @override
  String get aiAgentPrompt => 'Ask the agent';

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
  String aiAgentAnsweredBy(String source) {
    return 'Answered by $source';
  }

  @override
  String aiAnswersFrom(String source) {
    return 'Answers come from $source.';
  }

  @override
  String aiAgentBrowser(String name) {
    return '$name in this browser';
  }

  @override
  String get aiAgentObservantNote =>
      'Here it can also change ObservANT\'s settings.';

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
  String get boardHeading => 'Board';

  @override
  String get statusLedLabel => 'Status LED';

  @override
  String get applyButton => 'Apply';

  @override
  String get pulseButton => 'Pulse 0.5 s';

  @override
  String get offButton => 'Off';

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
  String detectionFound(int count) {
    return '$count found';
  }

  @override
  String get classesAll => 'All classes';

  @override
  String detectionSummary(int count, String objects) {
    return '$count found: $objects';
  }

  @override
  String get detectionNone => 'Nothing found';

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
  String get profilingMedian => 'Median';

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
  String get profilingPartPreprocess => 'Prepare the input';

  @override
  String get profilingPartModel => 'Run the model';

  @override
  String get profilingPartPostprocess => 'Decode the output';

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
}
