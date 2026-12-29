// ignore_for_file: deprecated_member_use
import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:material_ui/material_ui.dart' show GlobalMaterialLocalizations;
import 'package:intl/intl.dart' as intl;

import 'app_localizations_de.dart';
import 'app_localizations_en.dart';

// ignore_for_file: type=lint

/// Callers can lookup localized strings with an instance of AppLocalizations
/// returned by `AppLocalizations.of(context)`.
///
/// Applications need to include `AppLocalizations.delegate()` in their app's
/// `localizationDelegates` list, and the locales they support in the app's
/// `supportedLocales` list. For example:
///
/// ```dart
/// import 'l10n/app_localizations.dart';
///
/// return MaterialApp(
///   localizationsDelegates: AppLocalizations.localizationsDelegates,
///   supportedLocales: AppLocalizations.supportedLocales,
///   home: MyApplicationHome(),
/// );
/// ```
///
/// ## Update pubspec.yaml
///
/// Please make sure to update your pubspec.yaml to include the following
/// packages:
///
/// ```yaml
/// dependencies:
///   # Internationalization support.
///   flutter_localizations:
///     sdk: flutter
///   intl: any # Use the pinned version from flutter_localizations
///
///   # Rest of dependencies
/// ```
///
/// ## iOS Applications
///
/// iOS applications define key application metadata, including supported
/// locales, in an Info.plist file that is built into the application bundle.
/// To configure the locales supported by your app, you’ll need to edit this
/// file.
///
/// First, open your project’s ios/Runner.xcworkspace Xcode workspace file.
/// Then, in the Project Navigator, open the Info.plist file under the Runner
/// project’s Runner folder.
///
/// Next, select the Information Property List item, select Add Item from the
/// Editor menu, then select Localizations from the pop-up menu.
///
/// Select and expand the newly-created Localizations item then, for each
/// locale your application supports, add a new item and select the locale
/// you wish to add from the pop-up menu in the Value field. This list should
/// be consistent with the languages listed in the AppLocalizations.supportedLocales
/// property.
abstract class AppLocalizations {
  AppLocalizations(String locale)
    : localeName = intl.Intl.canonicalizedLocale(locale.toString());

  final String localeName;

  static AppLocalizations? of(BuildContext context) {
    return Localizations.of<AppLocalizations>(context, AppLocalizations);
  }

  static const LocalizationsDelegate<AppLocalizations> delegate =
      _AppLocalizationsDelegate();

  /// A list of this localizations delegate along with the default localizations
  /// delegates.
  ///
  /// Returns a list of localizations delegates containing this delegate along with
  /// GlobalMaterialLocalizations.delegates.
  ///
  /// Additional delegates can be added by appending to this list in
  /// MaterialApp. This list does not have to be used at all if a custom list
  /// of delegates is preferred or required.
  static const List<LocalizationsDelegate<dynamic>> localizationsDelegates =
      <LocalizationsDelegate<dynamic>>[
        delegate,
        ...GlobalMaterialLocalizations.delegates,
      ];

  /// A list of this localizations delegate's supported locales.
  static const List<Locale> supportedLocales = <Locale>[
    Locale('de'),
    Locale('en'),
  ];

  /// No description provided for @aboutme.
  ///
  /// In en, this message translates to:
  /// **'About me'**
  String get aboutme;

  /// No description provided for @aboutMeBlog.
  ///
  /// In en, this message translates to:
  /// **'Read my blog'**
  String get aboutMeBlog;

  /// No description provided for @imageDetectionNativeHint.
  ///
  /// In en, this message translates to:
  /// **'Choose an image file. It stays on this device: the Rust core detects here.'**
  String get imageDetectionNativeHint;

  /// No description provided for @imageDetectionFileType.
  ///
  /// In en, this message translates to:
  /// **'Images'**
  String get imageDetectionFileType;

  /// No description provided for @imageDetectionNativeSummary.
  ///
  /// In en, this message translates to:
  /// **'{count} found in {time} by the Rust core'**
  String imageDetectionNativeSummary(int count, String time);

  /// No description provided for @imageDetectionFailed.
  ///
  /// In en, this message translates to:
  /// **'Detection failed: {message}'**
  String imageDetectionFailed(String message);

  /// No description provided for @speechToTextHint.
  ///
  /// In en, this message translates to:
  /// **'Record a short clip from the microphone. The Rust core transcribes it here, and the clip is deleted afterwards.'**
  String get speechToTextHint;

  /// No description provided for @speechToTextRecord.
  ///
  /// In en, this message translates to:
  /// **'Record'**
  String get speechToTextRecord;

  /// No description provided for @speechToTextStop.
  ///
  /// In en, this message translates to:
  /// **'Stop and transcribe'**
  String get speechToTextStop;

  /// No description provided for @speechToTextRecording.
  ///
  /// In en, this message translates to:
  /// **'Recording… speak now'**
  String get speechToTextRecording;

  /// No description provided for @speechToTextTranscribing.
  ///
  /// In en, this message translates to:
  /// **'Transcribing…'**
  String get speechToTextTranscribing;

  /// No description provided for @speechToTextTranscript.
  ///
  /// In en, this message translates to:
  /// **'Transcript'**
  String get speechToTextTranscript;

  /// No description provided for @speechToTextEmpty.
  ///
  /// In en, this message translates to:
  /// **'No speech was recognised.'**
  String get speechToTextEmpty;

  /// No description provided for @speechToTextNoMicrophone.
  ///
  /// In en, this message translates to:
  /// **'No microphone is available.'**
  String get speechToTextNoMicrophone;

  /// No description provided for @speechToTextFailed.
  ///
  /// In en, this message translates to:
  /// **'Speech to text failed: {message}'**
  String speechToTextFailed(String message);

  /// No description provided for @imageDetectionHint.
  ///
  /// In en, this message translates to:
  /// **'Pick an image or drop one on the page. It stays in this browser: the model runs here.'**
  String get imageDetectionHint;

  /// No description provided for @imageDetectionPick.
  ///
  /// In en, this message translates to:
  /// **'Pick an image'**
  String get imageDetectionPick;

  /// No description provided for @imageDetectionExample.
  ///
  /// In en, this message translates to:
  /// **'Try an example'**
  String get imageDetectionExample;

  /// No description provided for @imageDetectionDetecting.
  ///
  /// In en, this message translates to:
  /// **'Detecting…'**
  String get imageDetectionDetecting;

  /// No description provided for @inferenceModel.
  ///
  /// In en, this message translates to:
  /// **'Model'**
  String get inferenceModel;

  /// No description provided for @inferenceNodes.
  ///
  /// In en, this message translates to:
  /// **'Nodes on the provider'**
  String get inferenceNodes;

  /// No description provided for @inferenceErrorModelMissing.
  ///
  /// In en, this message translates to:
  /// **'the model is not published here'**
  String get inferenceErrorModelMissing;

  /// No description provided for @inferenceErrorModelHash.
  ///
  /// In en, this message translates to:
  /// **'the model differs from its published SHA-256'**
  String get inferenceErrorModelHash;

  /// No description provided for @imageDetectionNothing.
  ///
  /// In en, this message translates to:
  /// **'Nothing found at {threshold} or more.'**
  String imageDetectionNothing(double threshold);

  /// No description provided for @imageDetectionSummary.
  ///
  /// In en, this message translates to:
  /// **'{count} found in {time} on the {provider}'**
  String imageDetectionSummary(int count, String time, String provider);

  /// No description provided for @inferenceNodesOnProvider.
  ///
  /// In en, this message translates to:
  /// **'{onProvider} of {nodes}'**
  String inferenceNodesOnProvider(int onProvider, int nodes);

  /// No description provided for @inferenceBuild.
  ///
  /// In en, this message translates to:
  /// **'ONNX Runtime build'**
  String get inferenceBuild;

  /// No description provided for @inferenceOrtVersion.
  ///
  /// In en, this message translates to:
  /// **'ONNX Runtime'**
  String get inferenceOrtVersion;

  /// No description provided for @inferenceProvider.
  ///
  /// In en, this message translates to:
  /// **'Runs on'**
  String get inferenceProvider;

  /// No description provided for @inferenceProviderGpu.
  ///
  /// In en, this message translates to:
  /// **'GPU (WebGPU)'**
  String get inferenceProviderGpu;

  /// No description provided for @inferenceProviderCpu.
  ///
  /// In en, this message translates to:
  /// **'CPU (WebAssembly)'**
  String get inferenceProviderCpu;

  /// No description provided for @inferenceReason.
  ///
  /// In en, this message translates to:
  /// **'Why this build'**
  String get inferenceReason;

  /// No description provided for @inferenceReasonJspiWebgpu.
  ///
  /// In en, this message translates to:
  /// **'WebGPU answered with an adapter, and the browser has WebAssembly JSPI.'**
  String get inferenceReasonJspiWebgpu;

  /// No description provided for @inferenceReasonNoJspi.
  ///
  /// In en, this message translates to:
  /// **'WebGPU answered with an adapter, but the browser lacks WebAssembly JSPI.'**
  String get inferenceReasonNoJspi;

  /// No description provided for @inferenceReasonNoSecureContext.
  ///
  /// In en, this message translates to:
  /// **'CPU: the page is not a secure context (HTTPS), so it has no WebGPU.'**
  String get inferenceReasonNoSecureContext;

  /// No description provided for @inferenceReasonNoWebgpu.
  ///
  /// In en, this message translates to:
  /// **'CPU: this browser has no WebGPU.'**
  String get inferenceReasonNoWebgpu;

  /// No description provided for @inferenceReasonNoAdapter.
  ///
  /// In en, this message translates to:
  /// **'CPU: WebGPU found no GPU adapter.'**
  String get inferenceReasonNoAdapter;

  /// No description provided for @inferenceReasonAdapterError.
  ///
  /// In en, this message translates to:
  /// **'CPU: the GPU adapter request failed.'**
  String get inferenceReasonAdapterError;

  /// No description provided for @inferenceReasonAdapterTimeout.
  ///
  /// In en, this message translates to:
  /// **'CPU: the GPU adapter did not answer in time.'**
  String get inferenceReasonAdapterTimeout;

  /// No description provided for @inferenceReasonRequested.
  ///
  /// In en, this message translates to:
  /// **'This build was asked for.'**
  String get inferenceReasonRequested;

  /// No description provided for @inferenceAdapter.
  ///
  /// In en, this message translates to:
  /// **'GPU adapter'**
  String get inferenceAdapter;

  /// No description provided for @inferenceAdapterNone.
  ///
  /// In en, this message translates to:
  /// **'none'**
  String get inferenceAdapterNone;

  /// No description provided for @inferenceSecureContext.
  ///
  /// In en, this message translates to:
  /// **'Secure context'**
  String get inferenceSecureContext;

  /// No description provided for @inferenceIsolated.
  ///
  /// In en, this message translates to:
  /// **'Cross-origin isolated'**
  String get inferenceIsolated;

  /// No description provided for @inferenceThreads.
  ///
  /// In en, this message translates to:
  /// **'Threads'**
  String get inferenceThreads;

  /// No description provided for @inferenceVerified.
  ///
  /// In en, this message translates to:
  /// **'Files checked (SHA-256)'**
  String get inferenceVerified;

  /// No description provided for @inferenceNotLoaded.
  ///
  /// In en, this message translates to:
  /// **'not loaded yet'**
  String get inferenceNotLoaded;

  /// No description provided for @inferenceYes.
  ///
  /// In en, this message translates to:
  /// **'yes'**
  String get inferenceYes;

  /// No description provided for @inferenceNo.
  ///
  /// In en, this message translates to:
  /// **'no'**
  String get inferenceNo;

  /// No description provided for @inferencePlanning.
  ///
  /// In en, this message translates to:
  /// **'Checking this browser…'**
  String get inferencePlanning;

  /// No description provided for @inferenceErrorUnverifiable.
  ///
  /// In en, this message translates to:
  /// **'its files cannot be checked without a secure context'**
  String get inferenceErrorUnverifiable;

  /// No description provided for @inferenceErrorHashMismatch.
  ///
  /// In en, this message translates to:
  /// **'a file differs from its published SHA-256'**
  String get inferenceErrorHashMismatch;

  /// No description provided for @inferenceErrorFetch.
  ///
  /// In en, this message translates to:
  /// **'a file could not be downloaded'**
  String get inferenceErrorFetch;

  /// No description provided for @inferenceErrorNotStaged.
  ///
  /// In en, this message translates to:
  /// **'this site publishes no ONNX Runtime build for this browser'**
  String get inferenceErrorNotStaged;

  /// No description provided for @inferenceErrorWorker.
  ///
  /// In en, this message translates to:
  /// **'the inference worker did not start'**
  String get inferenceErrorWorker;

  /// No description provided for @inferenceErrorPagePart.
  ///
  /// In en, this message translates to:
  /// **'a part of this page did not load'**
  String get inferenceErrorPagePart;

  /// No description provided for @inferenceErrorTimeout.
  ///
  /// In en, this message translates to:
  /// **'the inference worker did not answer in time'**
  String get inferenceErrorTimeout;

  /// No description provided for @inferenceErrorNotWeb.
  ///
  /// In en, this message translates to:
  /// **'it runs in the browser version of this app'**
  String get inferenceErrorNotWeb;

  /// A reason code this app version does not know
  ///
  /// In en, this message translates to:
  /// **'Reason: {code}'**
  String inferenceReasonUnknown(String code);

  /// No description provided for @inferenceThreadsNotIsolated.
  ///
  /// In en, this message translates to:
  /// **'{count} (the page is not cross-origin isolated)'**
  String inferenceThreadsNotIsolated(int count);

  /// A software GPU adapter such as SwiftShader
  ///
  /// In en, this message translates to:
  /// **'{label} (software)'**
  String inferenceAdapterSoftware(String label);

  /// No description provided for @inferenceUnavailable.
  ///
  /// In en, this message translates to:
  /// **'Local inference is unavailable: {reason}'**
  String inferenceUnavailable(String reason);

  /// No description provided for @inferenceDetails.
  ///
  /// In en, this message translates to:
  /// **'Technical details'**
  String get inferenceDetails;

  /// A refusal this app version has no text for
  ///
  /// In en, this message translates to:
  /// **'{code}: {message}'**
  String inferenceErrorOther(String code, String message);

  /// Opens the licenses page of the web build
  ///
  /// In en, this message translates to:
  /// **'Everything this web app ships, read from its own build: each component, its license and the files it covers.'**
  String get webLicensesIntro;

  /// How many files the web build ships and how many inventory components cover them
  ///
  /// In en, this message translates to:
  /// **'{files} files in {components} components'**
  String webLicensesSummary(int files, int components);

  /// The web build was made without scripts/licenses/web-license-inventory.py
  ///
  /// In en, this message translates to:
  /// **'This build carries no license inventory of its web files.'**
  String get webLicensesMissing;

  /// One license text of a component did not load
  ///
  /// In en, this message translates to:
  /// **'The license text could not be loaded.'**
  String get webLicensesTextFailed;

  /// Heading of the files a component covers
  ///
  /// In en, this message translates to:
  /// **'Shipped files ({count})'**
  String webLicensesFiles(int count);

  /// The projects whose notices the Flutter engine entry carries
  ///
  /// In en, this message translates to:
  /// **'Notices included: {names}'**
  String webLicensesIncludes(String names);

  /// Where a component comes from
  ///
  /// In en, this message translates to:
  /// **'Source: {url}'**
  String webLicensesSource(String url);

  /// Group of the app's own files
  ///
  /// In en, this message translates to:
  /// **'This app'**
  String get webLicensesGroupApp;

  /// Group of CanvasKit, Skwasm and the Flutter tool's output
  ///
  /// In en, this message translates to:
  /// **'Flutter web engine'**
  String get webLicensesGroupEngine;

  /// Group of the Dart packages compiled into the app
  ///
  /// In en, this message translates to:
  /// **'Dart packages'**
  String get webLicensesGroupDart;

  /// Group of the Rust and SQLite WebAssembly modules
  ///
  /// In en, this message translates to:
  /// **'WebAssembly modules'**
  String get webLicensesGroupWasm;

  /// Group of the crates compiled into the wasm modules
  ///
  /// In en, this message translates to:
  /// **'Rust crates in the WebAssembly modules'**
  String get webLicensesGroupCargo;

  /// Group of the staged ONNX Runtime Web builds
  ///
  /// In en, this message translates to:
  /// **'ONNX Runtime Web'**
  String get webLicensesGroupOrt;

  /// Group of the mirrored models
  ///
  /// In en, this message translates to:
  /// **'AI models'**
  String get webLicensesGroupModels;

  /// Group of the shipped fonts
  ///
  /// In en, this message translates to:
  /// **'Fonts'**
  String get webLicensesGroupFonts;

  /// Group of bundled JavaScript such as gstwebrtc-api
  ///
  /// In en, this message translates to:
  /// **'JavaScript libraries'**
  String get webLicensesGroupJavascript;

  /// Status line while something it watches is in view; what is the watched classes, e.g. "Cat" or "Cat / dog".
  ///
  /// In en, this message translates to:
  /// **'{what} in view'**
  String detectionInView(String what);

  /// No description provided for @detectionLastSeen.
  ///
  /// In en, this message translates to:
  /// **'Last seen: {when}'**
  String detectionLastSeen(String when);

  /// No description provided for @detectionNotSeenYet.
  ///
  /// In en, this message translates to:
  /// **'Nothing seen yet'**
  String get detectionNotSeenYet;

  /// No description provided for @detectionLastArrival.
  ///
  /// In en, this message translates to:
  /// **'The last arrival'**
  String get detectionLastArrival;

  /// No description provided for @detectionArrivalVideo.
  ///
  /// In en, this message translates to:
  /// **'Watch the arrival'**
  String get detectionArrivalVideo;

  /// No description provided for @detectionEarlierVideos.
  ///
  /// In en, this message translates to:
  /// **'Earlier videos:'**
  String get detectionEarlierVideos;

  /// Rail entry and heading of the camera pages.
  ///
  /// In en, this message translates to:
  /// **'Camera'**
  String get cameraNav;

  /// No description provided for @cameraModeLive.
  ///
  /// In en, this message translates to:
  /// **'Live'**
  String get cameraModeLive;

  /// No description provided for @cameraModePhoto.
  ///
  /// In en, this message translates to:
  /// **'Photo'**
  String get cameraModePhoto;

  /// No description provided for @cameraModeSettings.
  ///
  /// In en, this message translates to:
  /// **'Settings'**
  String get cameraModeSettings;

  /// Label of the picker for what the detector runs on, the CPU or a GPU.
  ///
  /// In en, this message translates to:
  /// **'Device'**
  String get detectionDevice;

  /// No description provided for @devicesNav.
  ///
  /// In en, this message translates to:
  /// **'Devices'**
  String get devicesNav;

  /// No description provided for @deviceTitle.
  ///
  /// In en, this message translates to:
  /// **'ESP32-S3 board'**
  String get deviceTitle;

  /// No description provided for @deviceIntro.
  ///
  /// In en, this message translates to:
  /// **'A small board on a USB port. It reports its state here, and you can switch its LED.'**
  String get deviceIntro;

  /// Added to deviceIntro where the app's own camera reports to the board
  ///
  /// In en, this message translates to:
  /// **'Whenever the camera detects something, the LED flashes.'**
  String get deviceIntroCamera;

  /// No description provided for @deviceDesktopOnly.
  ///
  /// In en, this message translates to:
  /// **'The link to the board is built for the desktop app on Linux and Windows. This build has no serial port.'**
  String get deviceDesktopOnly;

  /// Over the technical message of a failed scan, connection or command
  ///
  /// In en, this message translates to:
  /// **'There is a problem with the board.'**
  String get deviceFailed;

  /// No description provided for @devicePort.
  ///
  /// In en, this message translates to:
  /// **'Serial port'**
  String get devicePort;

  /// No description provided for @devicePortNone.
  ///
  /// In en, this message translates to:
  /// **'No serial port found'**
  String get devicePortNone;

  /// No description provided for @devicePortSelect.
  ///
  /// In en, this message translates to:
  /// **'Select a port'**
  String get devicePortSelect;

  /// No description provided for @devicePortRescan.
  ///
  /// In en, this message translates to:
  /// **'Rescan serial ports'**
  String get devicePortRescan;

  /// No description provided for @devicePortHint.
  ///
  /// In en, this message translates to:
  /// **'Attach the board with its USB port and rescan. It appears as a serial device from Espressif.'**
  String get devicePortHint;

  /// No description provided for @devicePortCount.
  ///
  /// In en, this message translates to:
  /// **'{boards, plural, =0{No Espressif board} =1{1 Espressif board} other{{boards} Espressif boards}} on {ports, plural, =1{1 serial port} other{{ports} serial ports}}'**
  String devicePortCount(int boards, int ports);

  /// No description provided for @deviceConnect.
  ///
  /// In en, this message translates to:
  /// **'Connect'**
  String get deviceConnect;

  /// No description provided for @deviceDisconnect.
  ///
  /// In en, this message translates to:
  /// **'Disconnect'**
  String get deviceDisconnect;

  /// No description provided for @deviceConnected.
  ///
  /// In en, this message translates to:
  /// **'Connected'**
  String get deviceConnected;

  /// No description provided for @deviceConnecting.
  ///
  /// In en, this message translates to:
  /// **'Connecting…'**
  String get deviceConnecting;

  /// No description provided for @deviceDisconnected.
  ///
  /// In en, this message translates to:
  /// **'Disconnected'**
  String get deviceDisconnected;

  /// No description provided for @deviceError.
  ///
  /// In en, this message translates to:
  /// **'Error'**
  String get deviceError;

  /// No description provided for @deviceUptime.
  ///
  /// In en, this message translates to:
  /// **'Uptime'**
  String get deviceUptime;

  /// No description provided for @deviceFreeHeap.
  ///
  /// In en, this message translates to:
  /// **'Free heap'**
  String get deviceFreeHeap;

  /// No description provided for @deviceTemperature.
  ///
  /// In en, this message translates to:
  /// **'Chip temperature'**
  String get deviceTemperature;

  /// No description provided for @deviceBootButton.
  ///
  /// In en, this message translates to:
  /// **'BOOT button'**
  String get deviceBootButton;

  /// No description provided for @deviceButtonDown.
  ///
  /// In en, this message translates to:
  /// **'held down'**
  String get deviceButtonDown;

  /// No description provided for @deviceButtonUp.
  ///
  /// In en, this message translates to:
  /// **'released'**
  String get deviceButtonUp;

  /// No description provided for @deviceDetections.
  ///
  /// In en, this message translates to:
  /// **'Latest detections'**
  String get deviceDetections;

  /// No description provided for @deviceCamera.
  ///
  /// In en, this message translates to:
  /// **'On-device camera'**
  String get deviceCamera;

  /// No description provided for @deviceCameraNothing.
  ///
  /// In en, this message translates to:
  /// **'no hits yet'**
  String get deviceCameraNothing;

  /// No description provided for @deviceCameraHits.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 hit} other{{count} hits}}, {percent} %'**
  String deviceCameraHits(int count, int percent);

  /// No description provided for @devicePing.
  ///
  /// In en, this message translates to:
  /// **'Ping (last id {id})'**
  String devicePing(String id);

  /// No description provided for @deviceLedNote.
  ///
  /// In en, this message translates to:
  /// **'The board shows any colour as on and black as off. A detection flashes the LED for 120 to 300 ms.'**
  String get deviceLedNote;

  /// No description provided for @deviceWebSerialMissing.
  ///
  /// In en, this message translates to:
  /// **'This browser has no Web Serial. Open the page in Chromium, Chrome or Edge, over HTTPS or on localhost; Firefox and Safari cannot reach the board.'**
  String get deviceWebSerialMissing;

  /// No description provided for @deviceWebSerialAdd.
  ///
  /// In en, this message translates to:
  /// **'Add a board'**
  String get deviceWebSerialAdd;

  /// No description provided for @deviceWebSerialHint.
  ///
  /// In en, this message translates to:
  /// **'Add the board: the browser asks which serial port this page may open.'**
  String get deviceWebSerialHint;

  /// No description provided for @cameraNotReachable.
  ///
  /// In en, this message translates to:
  /// **'No ObservANT camera answers here. These settings live on an ObservANT camera\'s own page.'**
  String get cameraNotReachable;

  /// No description provided for @cameraRotation.
  ///
  /// In en, this message translates to:
  /// **'Rotation'**
  String get cameraRotation;

  /// No description provided for @cameraSensitivity.
  ///
  /// In en, this message translates to:
  /// **'Detection sensitivity'**
  String get cameraSensitivity;

  /// No description provided for @cameraSensitivityHelp.
  ///
  /// In en, this message translates to:
  /// **'Higher means fewer false alarms; lower finds one in poor light too.'**
  String get cameraSensitivityHelp;

  /// No description provided for @cameraName.
  ///
  /// In en, this message translates to:
  /// **'Name'**
  String get cameraName;

  /// No description provided for @cameraSave.
  ///
  /// In en, this message translates to:
  /// **'Save'**
  String get cameraSave;

  /// No description provided for @cameraSaved.
  ///
  /// In en, this message translates to:
  /// **'Saved'**
  String get cameraSaved;

  /// No description provided for @cameraSaveFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not save'**
  String get cameraSaveFailed;

  /// No description provided for @cameraInfo.
  ///
  /// In en, this message translates to:
  /// **'Camera info'**
  String get cameraInfo;

  /// No description provided for @cameraDevice.
  ///
  /// In en, this message translates to:
  /// **'Camera'**
  String get cameraDevice;

  /// No description provided for @cameraResolution.
  ///
  /// In en, this message translates to:
  /// **'Resolution'**
  String get cameraResolution;

  /// No description provided for @cameraFrameRate.
  ///
  /// In en, this message translates to:
  /// **'Frame rate'**
  String get cameraFrameRate;

  /// No description provided for @cameraRunsOn.
  ///
  /// In en, this message translates to:
  /// **'The model runs on'**
  String get cameraRunsOn;

  /// No description provided for @cameraRunsOnHelp.
  ///
  /// In en, this message translates to:
  /// **'Automatic lets ObservANT decide. The picture keeps streaming while the model moves.'**
  String get cameraRunsOnHelp;

  /// No description provided for @cameraDeviceAutomatic.
  ///
  /// In en, this message translates to:
  /// **'Automatic'**
  String get cameraDeviceAutomatic;

  /// No description provided for @cameraDeviceFind.
  ///
  /// In en, this message translates to:
  /// **'Find what this camera\'s computer offers; it can take some seconds'**
  String get cameraDeviceFind;

  /// No description provided for @cameraDeviceSwitching.
  ///
  /// In en, this message translates to:
  /// **'Switching …'**
  String get cameraDeviceSwitching;

  /// Under the device menu on the camera's settings page; the reason is ObservANT's own English text.
  ///
  /// In en, this message translates to:
  /// **'The chosen device does not work here, so the model runs on another one: {reason}'**
  String cameraDeviceFailed(String reason);

  /// A device this package knows but the camera's computer cannot run; the reason is ObservANT's own English text.
  ///
  /// In en, this message translates to:
  /// **'Not usable here: {device}. {reason}'**
  String cameraDeviceRefused(String device, String reason);

  /// No description provided for @cameraDevicesUnknown.
  ///
  /// In en, this message translates to:
  /// **'The camera did not answer with its devices'**
  String get cameraDevicesUnknown;

  /// No description provided for @cameraDetection.
  ///
  /// In en, this message translates to:
  /// **'Detection'**
  String get cameraDetection;

  /// No description provided for @cameraOn.
  ///
  /// In en, this message translates to:
  /// **'on'**
  String get cameraOn;

  /// No description provided for @cameraOff.
  ///
  /// In en, this message translates to:
  /// **'off'**
  String get cameraOff;

  /// No description provided for @cameraModelRuns.
  ///
  /// In en, this message translates to:
  /// **'Model runs'**
  String get cameraModelRuns;

  /// No description provided for @cameraVisits.
  ///
  /// In en, this message translates to:
  /// **'Visits counted'**
  String get cameraVisits;

  /// Under the detection slider: the best score of the last detection, real or false, to set the slider just above a false one.
  ///
  /// In en, this message translates to:
  /// **'Last detection: {percent} %'**
  String cameraLastScore(int percent);

  /// Under the camera name when its /healthz says it is not ok; the problem is ObservANT's own English text.
  ///
  /// In en, this message translates to:
  /// **'The camera has a problem: {problem}'**
  String observantProblem(String problem);

  /// No description provided for @cameraProblem.
  ///
  /// In en, this message translates to:
  /// **'Problem'**
  String get cameraProblem;

  /// Button under the camera preview: the boxed spots are no cat and are ignored from now on.
  ///
  /// In en, this message translates to:
  /// **'False alarm'**
  String get cameraFalseAlarm;

  /// No description provided for @cameraFalseAlarmHelp.
  ///
  /// In en, this message translates to:
  /// **'Ignores the boxed spot from now on, such as a drying rack the camera takes for a cat.'**
  String get cameraFalseAlarmHelp;

  /// How many spots were marked "not a cat"; they show grey over the preview.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 spot is ignored (grey on the preview)} other{{count} spots are ignored (grey on the preview)}}'**
  String cameraIgnoredSpots(int count);

  /// Button beside the ignored spots: forget them all.
  ///
  /// In en, this message translates to:
  /// **'Watch again'**
  String get cameraWatchAgain;

  /// Under the camera name once its /healthz stopped answering; time is when it stopped.
  ///
  /// In en, this message translates to:
  /// **'Camera unreachable since {time}'**
  String observantUnreachable(String time);

  /// Button under the three latest visits: shows the whole visit log.
  ///
  /// In en, this message translates to:
  /// **'All {count} visits'**
  String detectionAllVisits(int count);

  /// Button under the whole visit log: back to the three latest.
  ///
  /// In en, this message translates to:
  /// **'Fewer visits'**
  String get detectionFewerVisits;

  /// Heading over the other ObservANT cameras this one lists as peers.
  ///
  /// In en, this message translates to:
  /// **'Other cameras'**
  String get observantOthers;

  /// Under another ObservANT camera that does not answer this page.
  ///
  /// In en, this message translates to:
  /// **'Not reachable'**
  String get observantPeerUnreachable;

  /// Row of the camera info table: the ObservANT build.
  ///
  /// In en, this message translates to:
  /// **'Version'**
  String get cameraVersion;

  /// Row of the camera info table: whether ObservANT pixelates all but the detected animals.
  ///
  /// In en, this message translates to:
  /// **'Privacy filter'**
  String get cameraPrivacy;

  /// Value of the privacy filter row when privacy = "pixelate".
  ///
  /// In en, this message translates to:
  /// **'pixelates all but the detected animals (set in the settings file)'**
  String get cameraPrivacyPixelate;

  /// Value of the privacy filter row when the filter is off.
  ///
  /// In en, this message translates to:
  /// **'off (set in the settings file)'**
  String get cameraPrivacyOff;

  /// Heading on the camera's settings page above the watched object classes.
  ///
  /// In en, this message translates to:
  /// **'What it detects'**
  String get cameraClasses;

  /// Hint of the menu that adds a watched class.
  ///
  /// In en, this message translates to:
  /// **'Add a class'**
  String get cameraAddClass;

  /// Help under the watched classes on the camera's settings page.
  ///
  /// In en, this message translates to:
  /// **'Visits, notifications and boxes count these objects (COCO classes; cat is the default). A change applies at the next model run. The privacy filter keeps every one of them sharp, people too.'**
  String get cameraClassesHelp;

  /// Shown instead of the class editor's help while ObservANT's privacy filter is on.
  ///
  /// In en, this message translates to:
  /// **'The privacy filter is on, so only the settings file (observant.toml) can change these.'**
  String get cameraClassesLocked;

  /// Button under the settings page's not-reachable text that asks the camera again.
  ///
  /// In en, this message translates to:
  /// **'Try again'**
  String get cameraRetry;

  /// Status line on the live camera page while ObservANT's picture is black, as at night without IR.
  ///
  /// In en, this message translates to:
  /// **'Too dark: the camera sees black and detects nothing'**
  String get detectionTooDark;

  /// Button on the live camera page that opens the panel of performance numbers.
  ///
  /// In en, this message translates to:
  /// **'Stats'**
  String get devStats;

  /// The stats panel before any number arrived.
  ///
  /// In en, this message translates to:
  /// **'No numbers yet: the camera reports none, and the browser plays nothing.'**
  String get devStatsNone;

  /// Stats row: frames the camera delivers per second.
  ///
  /// In en, this message translates to:
  /// **'Camera'**
  String get devStatsCamera;

  /// Measured frames per second of the configured rate.
  ///
  /// In en, this message translates to:
  /// **'{fps} of {configured} fps'**
  String devStatsCameraValue(String fps, String configured);

  /// Stats row: the model's time per run and its runs per second.
  ///
  /// In en, this message translates to:
  /// **'Detection'**
  String get devStatsModel;

  /// Milliseconds per model run and runs per second.
  ///
  /// In en, this message translates to:
  /// **'{ms} ms per run, {rate} runs/s'**
  String devStatsModelValue(String ms, String rate);

  /// Stats row: ObservANT's CPU use and the system load.
  ///
  /// In en, this message translates to:
  /// **'CPU'**
  String get devStatsCpu;

  /// Process CPU in percent of one core, the core count, the 1-minute load average.
  ///
  /// In en, this message translates to:
  /// **'{percent} % of one core, {cores} cores, load {load}'**
  String devStatsCpuValue(String percent, String cores, String load);

  /// Stats row: ObservANT's resident memory.
  ///
  /// In en, this message translates to:
  /// **'Memory'**
  String get devStatsMemory;

  /// Stats row: the board's CPU temperature.
  ///
  /// In en, this message translates to:
  /// **'Temperature'**
  String get devStatsTemperature;

  /// Stats row: how long ObservANT has run.
  ///
  /// In en, this message translates to:
  /// **'Running for'**
  String get devStatsUptime;

  /// Uptime in hours and minutes.
  ///
  /// In en, this message translates to:
  /// **'{hours} h {minutes} min'**
  String devStatsUptimeValue(String hours, String minutes);

  /// Stats row: browser tabs on the stream.
  ///
  /// In en, this message translates to:
  /// **'Viewers'**
  String get devStatsViewers;

  /// Stats row: what this browser plays.
  ///
  /// In en, this message translates to:
  /// **'This browser'**
  String get devStatsBrowser;

  /// Frames per second received, picture size, frames dropped so far.
  ///
  /// In en, this message translates to:
  /// **'{fps} fps, {size}, {dropped} dropped'**
  String devStatsBrowserValue(String fps, String size, String dropped);

  /// Under the camera name when its /healthz says privacy is pixelate.
  ///
  /// In en, this message translates to:
  /// **'Privacy filter on: everything but the detected animals is pixelated'**
  String get observantPixelated;

  /// Heading over the pictures of the latest arrivals on the camera's settings page.
  ///
  /// In en, this message translates to:
  /// **'Recent detections'**
  String get cameraRecentDetections;

  /// No description provided for @cameraRecentDetectionsHelp.
  ///
  /// In en, this message translates to:
  /// **'Was one of them a false alarm? Mark it, and the camera ignores that spot from now on.'**
  String get cameraRecentDetectionsHelp;

  /// Button under a recent arrival: its boxes become spots the camera ignores.
  ///
  /// In en, this message translates to:
  /// **'False alarm'**
  String get cameraWasFalseAlarm;

  /// Under a recent arrival whose spots are already ignored.
  ///
  /// In en, this message translates to:
  /// **'Ignored'**
  String get cameraSpotIgnored;

  /// Text under the detection sensitivity slider.
  ///
  /// In en, this message translates to:
  /// **'A detection counts from {percent} % certainty'**
  String cameraScoreValue(int percent);

  /// No description provided for @cameraRotateLeft.
  ///
  /// In en, this message translates to:
  /// **'Turn the picture left'**
  String get cameraRotateLeft;

  /// No description provided for @cameraRotateRight.
  ///
  /// In en, this message translates to:
  /// **'Turn the picture right'**
  String get cameraRotateRight;

  /// What a screen reader says for an earlier video's play link.
  ///
  /// In en, this message translates to:
  /// **'Video from {time}'**
  String detectionVideoFrom(String time);

  /// No description provided for @detectionRecentVisits.
  ///
  /// In en, this message translates to:
  /// **'Recent visits: {visits}'**
  String detectionRecentVisits(String visits);

  /// No description provided for @detectionVisitStay.
  ///
  /// In en, this message translates to:
  /// **'{time} ({minutes} min)'**
  String detectionVisitStay(String time, String minutes);

  /// No description provided for @webrtcConnecting.
  ///
  /// In en, this message translates to:
  /// **'Connecting to the signalling server'**
  String get webrtcConnecting;

  /// No description provided for @webrtcWaitingForCamera.
  ///
  /// In en, this message translates to:
  /// **'Waiting for a camera'**
  String get webrtcWaitingForCamera;

  /// No description provided for @webrtcNegotiating.
  ///
  /// In en, this message translates to:
  /// **'Negotiating the video stream'**
  String get webrtcNegotiating;

  /// No description provided for @webrtcStreaming.
  ///
  /// In en, this message translates to:
  /// **'Streaming'**
  String get webrtcStreaming;

  /// No description provided for @webrtcFailed.
  ///
  /// In en, this message translates to:
  /// **'The stream could not be started'**
  String get webrtcFailed;

  /// No description provided for @webrtcWebOnly.
  ///
  /// In en, this message translates to:
  /// **'The WebRTC stream plays only in the web app.'**
  String get webrtcWebOnly;

  /// No description provided for @webrtcSignallingLost.
  ///
  /// In en, this message translates to:
  /// **'Lost the signalling connection — retrying in {ms} ms.'**
  String webrtcSignallingLost(int ms);

  /// No description provided for @webrtcCameraGone.
  ///
  /// In en, this message translates to:
  /// **'The camera went offline.'**
  String get webrtcCameraGone;

  /// No description provided for @webrtcNoSession.
  ///
  /// In en, this message translates to:
  /// **'Could not open a session for the camera {camera}.'**
  String webrtcNoSession(String camera);

  /// No description provided for @webrtcPeerError.
  ///
  /// In en, this message translates to:
  /// **'The connection reported an error. If the camera is another device, check that the WebRTC UDP range reaches it.'**
  String get webrtcPeerError;

  /// No description provided for @webrtcPeerNotStarted.
  ///
  /// In en, this message translates to:
  /// **'Could not start the connection.'**
  String get webrtcPeerNotStarted;

  /// No description provided for @webrtcNoCamera.
  ///
  /// In en, this message translates to:
  /// **'Signalling is up, but no camera has announced itself. Start kataglyphis_observant on the camera host.'**
  String get webrtcNoCamera;

  /// No description provided for @webrtcExchangingCandidates.
  ///
  /// In en, this message translates to:
  /// **'Exchanging ICE candidates.'**
  String get webrtcExchangingCandidates;

  /// No description provided for @webrtcNoPicture.
  ///
  /// In en, this message translates to:
  /// **'The camera answers, but its video does not arrive. A firewall, a guest Wi-Fi or a VPN often blocks it. This page keeps trying.'**
  String get webrtcNoPicture;

  /// No description provided for @webrtcSeeConsole.
  ///
  /// In en, this message translates to:
  /// **'See the browser console for the underlying error.'**
  String get webrtcSeeConsole;

  /// Button on the live camera page that opens the visit statistics.
  ///
  /// In en, this message translates to:
  /// **'Visits'**
  String get visitStats;

  /// No description provided for @visitStatsNone.
  ///
  /// In en, this message translates to:
  /// **'No visits in the last {days} days.'**
  String visitStatsNone(int days);

  /// No description provided for @visitStatsSummary.
  ///
  /// In en, this message translates to:
  /// **'{today} today, {total} in {days} days'**
  String visitStatsSummary(int today, int total, int days);

  /// No description provided for @visitStatsAverageStay.
  ///
  /// In en, this message translates to:
  /// **'Average stay: {minutes} min'**
  String visitStatsAverageStay(String minutes);

  /// No description provided for @visitStatsPerDay.
  ///
  /// In en, this message translates to:
  /// **'Per day'**
  String get visitStatsPerDay;

  /// No description provided for @visitStatsPerHour.
  ///
  /// In en, this message translates to:
  /// **'By time of day'**
  String get visitStatsPerHour;

  /// Rail entry and heading of the assistant's pages.
  ///
  /// In en, this message translates to:
  /// **'Assistant'**
  String get assistantNav;

  /// No description provided for @aiSettings.
  ///
  /// In en, this message translates to:
  /// **'Model and settings'**
  String get aiSettings;

  /// No description provided for @aiWhoAnswers.
  ///
  /// In en, this message translates to:
  /// **'Who should answer in Chat and Agent?'**
  String get aiWhoAnswers;

  /// No description provided for @aiSourceEndpoint.
  ///
  /// In en, this message translates to:
  /// **'A server'**
  String get aiSourceEndpoint;

  /// No description provided for @aiSourceLocal.
  ///
  /// In en, this message translates to:
  /// **'This device'**
  String get aiSourceLocal;

  /// No description provided for @aiLocalUnavailable.
  ///
  /// In en, this message translates to:
  /// **'No language model runs on this device yet, so a server has to answer.'**
  String get aiLocalUnavailable;

  /// No description provided for @aiServerAsk.
  ///
  /// In en, this message translates to:
  /// **'Enter the address of the server that should answer you.'**
  String get aiServerAsk;

  /// No description provided for @aiServerAddress.
  ///
  /// In en, this message translates to:
  /// **'Address of the server'**
  String get aiServerAddress;

  /// No description provided for @aiServerModel.
  ///
  /// In en, this message translates to:
  /// **'Name of the model on the server'**
  String get aiServerModel;

  /// No description provided for @aiServerUse.
  ///
  /// In en, this message translates to:
  /// **'Use this server'**
  String get aiServerUse;

  /// No description provided for @aiServerInvalid.
  ///
  /// In en, this message translates to:
  /// **'This is not a server\'s address. One looks like this: http://192.0.2.10:8080'**
  String get aiServerInvalid;

  /// No description provided for @aiServerFirst.
  ///
  /// In en, this message translates to:
  /// **'Enter a server first'**
  String get aiServerFirst;

  /// No description provided for @epProbe.
  ///
  /// In en, this message translates to:
  /// **'Find the providers this package loads on this computer'**
  String get epProbe;

  /// No description provided for @aiProvider.
  ///
  /// In en, this message translates to:
  /// **'Execution provider'**
  String get aiProvider;

  /// No description provided for @aiModel.
  ///
  /// In en, this message translates to:
  /// **'Model'**
  String get aiModel;

  /// No description provided for @aiApiKey.
  ///
  /// In en, this message translates to:
  /// **'API key'**
  String get aiApiKey;

  /// No description provided for @aiSystemPrompt.
  ///
  /// In en, this message translates to:
  /// **'System prompt'**
  String get aiSystemPrompt;

  /// No description provided for @aiMaxTokens.
  ///
  /// In en, this message translates to:
  /// **'Maximum new tokens'**
  String get aiMaxTokens;

  /// No description provided for @aiTemperature.
  ///
  /// In en, this message translates to:
  /// **'Temperature'**
  String get aiTemperature;

  /// No description provided for @aiSeed.
  ///
  /// In en, this message translates to:
  /// **'Seed (empty: a fresh answer each time)'**
  String get aiSeed;

  /// No description provided for @aiJsonSchema.
  ///
  /// In en, this message translates to:
  /// **'JSON schema (empty: free text)'**
  String get aiJsonSchema;

  /// No description provided for @aiStop.
  ///
  /// In en, this message translates to:
  /// **'Stop strings, one per line'**
  String get aiStop;

  /// No description provided for @aiClear.
  ///
  /// In en, this message translates to:
  /// **'New conversation'**
  String get aiClear;

  /// Shown above the chat when a generation fails.
  ///
  /// In en, this message translates to:
  /// **'The model failed: {detail}'**
  String aiError(String detail);

  /// Shown when the language model directory does not load (kind model_load_failed).
  ///
  /// In en, this message translates to:
  /// **'The model could not be loaded; check the model folder.'**
  String get aiErrorModelLoad;

  /// Shown in the browser when a file of the page itself does not arrive as a question is asked.
  ///
  /// In en, this message translates to:
  /// **'A part of this page did not load; ask again, or reload the page.'**
  String get aiErrorPagePart;

  /// Shown when ONNX Runtime GenAI is missing (kind library_unavailable).
  ///
  /// In en, this message translates to:
  /// **'This build cannot run a model itself; use an endpoint.'**
  String get aiErrorLibrary;

  /// Shown when the execution provider is missing (kind provider_unavailable).
  ///
  /// In en, this message translates to:
  /// **'The chosen device is not available here; pick CPU.'**
  String get aiErrorProvider;

  /// Shown when the endpoint is unreachable or answers an error status.
  ///
  /// In en, this message translates to:
  /// **'The server did not answer properly; check its address and that it runs.'**
  String get aiErrorEndpoint;

  /// Shown when the endpoint does not connect or answer in time (kind endpoint_timed_out).
  ///
  /// In en, this message translates to:
  /// **'The server took too long to answer; try again, or a shorter question.'**
  String get aiErrorTimedOut;

  /// Shown when the tokenizer fails (kind tokenizer_failed).
  ///
  /// In en, this message translates to:
  /// **'The model\'s tokenizer failed; the model folder may be incomplete.'**
  String get aiErrorTokenizer;

  /// Shown when the chat template fails (kind chat_template_failed).
  ///
  /// In en, this message translates to:
  /// **'The model\'s chat template could not be applied; it may be no chat model.'**
  String get aiErrorChatTemplate;

  /// Shown when the prompt cannot be encoded (kind encode_failed).
  ///
  /// In en, this message translates to:
  /// **'The question could not be encoded for the model.'**
  String get aiErrorEncode;

  /// Shown when generation fails (kind generation_failed).
  ///
  /// In en, this message translates to:
  /// **'The model stopped with an error while answering.'**
  String get aiErrorGeneration;

  /// Shown when a streamed line exceeds the limit (kind stream_line_too_long).
  ///
  /// In en, this message translates to:
  /// **'The server sent a part of its answer that is too large.'**
  String get aiErrorStreamLine;

  /// Shown when a JSON schema is unsupported (kind json_schema_unsupported).
  ///
  /// In en, this message translates to:
  /// **'This model build cannot keep to a JSON schema; leave the schema empty.'**
  String get aiErrorJsonSchema;

  /// Shown when the model cannot embed (kind embeddings_unsupported).
  ///
  /// In en, this message translates to:
  /// **'This model cannot make embeddings.'**
  String get aiErrorEmbeddings;

  /// Shown when the messages or options are invalid (kind invalid_options).
  ///
  /// In en, this message translates to:
  /// **'The request was refused; check the settings.'**
  String get aiErrorInvalid;

  /// Shown when the prompt and the token budget pass the model's context (kind context_length_exceeded).
  ///
  /// In en, this message translates to:
  /// **'The conversation is too long for the model; clear it or allow fewer new tokens.'**
  String get aiErrorContextLength;

  /// Shown when the model ran and said nothing (kind no_answer); the detail names the way out.
  ///
  /// In en, this message translates to:
  /// **'The model gave no answer; ask again or put the question differently.'**
  String get aiErrorNoAnswer;

  /// The button that opens questions about the camera's visit log
  ///
  /// In en, this message translates to:
  /// **'Ask about the visits'**
  String get visitQuestions;

  /// Asks the language model for a summary of today's visits
  ///
  /// In en, this message translates to:
  /// **'Summarise today'**
  String get visitQuestionsSummarise;

  /// Shown above the questions
  ///
  /// In en, this message translates to:
  /// **'Answers come from the visit figures. A language model can be wrong, and it does not see the picture.'**
  String get visitQuestionsHint;

  /// Heading of the facts behind the last answer
  ///
  /// In en, this message translates to:
  /// **'What the model was told'**
  String get visitQuestionsFacts;

  /// The summary of a day without visits
  ///
  /// In en, this message translates to:
  /// **'No visits today.'**
  String get visitQuestionsNoVisits;

  /// No reply came from the camera
  ///
  /// In en, this message translates to:
  /// **'The camera did not answer.'**
  String get visitQuestionsUnreachable;

  /// The camera answered with an error
  ///
  /// In en, this message translates to:
  /// **'The camera could not answer: {reason}'**
  String visitQuestionsFailed(String reason);

  /// Under the camera's last answer: who gave it
  ///
  /// In en, this message translates to:
  /// **'Answered by {source}'**
  String visitQuestionsAnsweredBy(String source);

  /// ObservANT's answered_by local
  ///
  /// In en, this message translates to:
  /// **'the camera\'s own model ({model})'**
  String visitQuestionsByLocal(String model);

  /// ObservANT's answered_by endpoint
  ///
  /// In en, this message translates to:
  /// **'the camera\'s endpoint ({model})'**
  String visitQuestionsByEndpoint(String model);

  /// An act ObservANT's /ask waits to have approved
  ///
  /// In en, this message translates to:
  /// **'The camera\'s model asks to run {name} with {arguments}.'**
  String visitQuestionsApproval(String name, String arguments);

  /// The user's turn after approving an act
  ///
  /// In en, this message translates to:
  /// **'Approved: {name}'**
  String visitQuestionsApproved(String name);

  /// The user's turn after denying an act
  ///
  /// In en, this message translates to:
  /// **'Denied: {name}'**
  String visitQuestionsDenied(String name);

  /// The public site's line that opens the address field.
  ///
  /// In en, this message translates to:
  /// **'Connect your ObservANT camera'**
  String get observantHostedTitle;

  /// Above the address field on the public site, whose visitors may not know ObservANT.
  ///
  /// In en, this message translates to:
  /// **'ObservANT turns a small computer with a camera into a cat camera. If one runs in your home, enter its address, such as http://catcam.local:8080.'**
  String get observantHostedHelp;

  /// Heading of the live camera page's panel for an explicit ObservANT address (web only).
  ///
  /// In en, this message translates to:
  /// **'ObservANT address'**
  String get observantAddressTitle;

  /// Help under the address field.
  ///
  /// In en, this message translates to:
  /// **'Empty: the ObservANT that serves this page. Another camera: its address, such as http://catcam.local:8080.'**
  String get observantAddressHelp;

  /// Label of the address field.
  ///
  /// In en, this message translates to:
  /// **'Address'**
  String get observantAddressLabel;

  /// Saves the typed address and asks it.
  ///
  /// In en, this message translates to:
  /// **'Connect'**
  String get observantAddressConnect;

  /// Forgets the address; the page asks its own origin again.
  ///
  /// In en, this message translates to:
  /// **'Clear'**
  String get observantAddressClear;

  /// Asks the saved address again.
  ///
  /// In en, this message translates to:
  /// **'Check again'**
  String get observantAddressCheckAgain;

  /// Link to the ObservANT's own page at the typed address.
  ///
  /// In en, this message translates to:
  /// **'Open the camera\'s own page'**
  String get observantAddressOpenOwn;

  /// Status without an explicit address.
  ///
  /// In en, this message translates to:
  /// **'No address set: this page reads the ObservANT that serves it.'**
  String get observantAddressOwn;

  /// Status while the address's /healthz is asked.
  ///
  /// In en, this message translates to:
  /// **'Asking {address} …'**
  String observantAddressChecking(String address);

  /// Status while Chrome's Local Network Access prompt is open.
  ///
  /// In en, this message translates to:
  /// **'Chrome asks whether this site may reach devices on your local network. Choose Allow to read {address}.'**
  String observantAddressPrompting(String address);

  /// Status once the address answered as an ObservANT.
  ///
  /// In en, this message translates to:
  /// **'Connected to {name} (ObservANT {version}) at {address}.'**
  String observantAddressConnected(String name, String version, String address);

  /// Under the connected status: what a remote page can and cannot do.
  ///
  /// In en, this message translates to:
  /// **'From another page, ObservANT gives its status, visits and pictures. The live picture, settings and questions work on the camera\'s own page: ObservANT accepts them only from there.'**
  String get observantAddressRemoteLimits;

  /// Validation: the text is no URL.
  ///
  /// In en, this message translates to:
  /// **'This is not an address.'**
  String get observantAddressNotUrl;

  /// Validation: no http or https scheme.
  ///
  /// In en, this message translates to:
  /// **'Start with http:// or https://.'**
  String get observantAddressScheme;

  /// Validation: no host.
  ///
  /// In en, this message translates to:
  /// **'The address needs a host, such as catcam.local.'**
  String get observantAddressNoHost;

  /// Validation: user info in the URL.
  ///
  /// In en, this message translates to:
  /// **'Leave out user and password.'**
  String get observantAddressCredentials;

  /// Validation: a path, query or fragment.
  ///
  /// In en, this message translates to:
  /// **'Only the camera\'s address: no path, query or #.'**
  String get observantAddressPath;

  /// Validation: a port out of range.
  ///
  /// In en, this message translates to:
  /// **'The port must be between 1 and 65535.'**
  String get observantAddressPort;

  /// Heading of the notice when the page is https and the address http.
  ///
  /// In en, this message translates to:
  /// **'Blocked: this https page cannot reach an http address (mixed content)'**
  String get observantMixedContentTitle;

  /// Body of the mixed-content notice; two fixes follow.
  ///
  /// In en, this message translates to:
  /// **'Browsers block every request from a page loaded over https to a plain http address, so {address} was not asked. Either:'**
  String observantMixedContentBody(String address);

  /// First fix in the mixed-content notice.
  ///
  /// In en, this message translates to:
  /// **'serve ObservANT over https (scripts/linux/observant/serve.sh, or a reverse proxy whose name is in ObservANT\'s allowed_hosts) and enter its https:// address, or'**
  String get observantMixedContentFixHttps;

  /// Second fix in the mixed-content notice.
  ///
  /// In en, this message translates to:
  /// **'open the app over http in your network: the camera\'s own page at {address} serves it.'**
  String observantMixedContentFixHttp(String address);

  /// Notice when Chrome's Local Network Access permission is denied.
  ///
  /// In en, this message translates to:
  /// **'Local network access is blocked for this site, so Chrome refuses every request to {address}. To allow it: click the icon left of the address bar, open Site settings, set Local network access to Allow, then check again.'**
  String observantLocalNetworkRefused(String address);

  /// Notice when fetch failed: unreachable, CORS or a refusal the page cannot tell apart.
  ///
  /// In en, this message translates to:
  /// **'{address} gave no answer this page may read. Check the address and that ObservANT runs there. ObservANT answers another page only when that page\'s origin, {origin}, is in its read_origins list.'**
  String observantAddressUnreachable(String address, String origin);

  /// Added to the unreachable notice when Local Network Access applies.
  ///
  /// In en, this message translates to:
  /// **'If Chrome asked about local network access and the prompt was closed, check again and choose Allow.'**
  String get observantUnreachableLocalNetwork;

  /// Notice when the probe timed out.
  ///
  /// In en, this message translates to:
  /// **'{address} did not answer within {seconds} s.'**
  String observantTimedOut(String address, String seconds);

  /// Notice when ObservANT answered with an error status; reason is its own English text.
  ///
  /// In en, this message translates to:
  /// **'{address} refused with HTTP {status}: {reason}'**
  String observantRefusedStatus(String address, String status, String reason);

  /// Notice when the answer is no ObservANT /healthz.
  ///
  /// In en, this message translates to:
  /// **'{address} answered, but not as an ObservANT camera.'**
  String observantNotObservant(String address);

  /// No description provided for @cameraDetectionTitle.
  ///
  /// In en, this message translates to:
  /// **'Your camera'**
  String get cameraDetectionTitle;

  /// What the live camera page does, shown before the camera is on.
  ///
  /// In en, this message translates to:
  /// **'The model finds people, animals and things live in your camera\'s picture. The picture stays in this browser.'**
  String get cameraDetectionHint;

  /// No description provided for @cameraDetectionStart.
  ///
  /// In en, this message translates to:
  /// **'Detect on my camera'**
  String get cameraDetectionStart;

  /// Beside the live picture until the first frame has been looked at.
  ///
  /// In en, this message translates to:
  /// **'Loading the model. The first time takes a moment.'**
  String get cameraDetectionLoading;

  /// No description provided for @cameraDetectionStop.
  ///
  /// In en, this message translates to:
  /// **'Stop the camera'**
  String get cameraDetectionStop;

  /// No description provided for @cameraDetectionRate.
  ///
  /// In en, this message translates to:
  /// **'{fps} fps · {ms} ms per frame · {count} found'**
  String cameraDetectionRate(String fps, int ms, int count);

  /// No description provided for @cameraRefusedInsecure.
  ///
  /// In en, this message translates to:
  /// **'The camera needs a secure page (https or localhost).'**
  String get cameraRefusedInsecure;

  /// No description provided for @cameraRefusedUnsupported.
  ///
  /// In en, this message translates to:
  /// **'This build has no browser camera.'**
  String get cameraRefusedUnsupported;

  /// No description provided for @cameraRefusedDenied.
  ///
  /// In en, this message translates to:
  /// **'The camera was refused. Allow it for this page in the browser\'s site settings.'**
  String get cameraRefusedDenied;

  /// No description provided for @cameraRefusedNoCamera.
  ///
  /// In en, this message translates to:
  /// **'No camera is attached, or the chosen one is gone.'**
  String get cameraRefusedNoCamera;

  /// No description provided for @cameraRefusedInUse.
  ///
  /// In en, this message translates to:
  /// **'Another program holds the camera.'**
  String get cameraRefusedInUse;

  /// No description provided for @cameraRefusedOverconstrained.
  ///
  /// In en, this message translates to:
  /// **'The camera cannot give the asked size.'**
  String get cameraRefusedOverconstrained;

  /// No description provided for @cameraRefusedOther.
  ///
  /// In en, this message translates to:
  /// **'The camera did not start: {message}'**
  String cameraRefusedOther(String message);

  /// No description provided for @aiAdvanced.
  ///
  /// In en, this message translates to:
  /// **'Advanced'**
  String get aiAdvanced;

  /// No description provided for @aiTopK.
  ///
  /// In en, this message translates to:
  /// **'Top-k (0 keeps every token)'**
  String get aiTopK;

  /// No description provided for @aiTopP.
  ///
  /// In en, this message translates to:
  /// **'Top-p'**
  String get aiTopP;

  /// No description provided for @aiBrowserBackend.
  ///
  /// In en, this message translates to:
  /// **'Runs on'**
  String get aiBrowserBackend;

  /// No description provided for @aiBrowserBackendAuto.
  ///
  /// In en, this message translates to:
  /// **'Automatic: WebGPU on a real GPU, otherwise the CPU'**
  String get aiBrowserBackendAuto;

  /// No description provided for @aiBrowserBackendWebgpu.
  ///
  /// In en, this message translates to:
  /// **'WebGPU'**
  String get aiBrowserBackendWebgpu;

  /// No description provided for @aiBrowserBackendCpu.
  ///
  /// In en, this message translates to:
  /// **'CPU (WebAssembly)'**
  String get aiBrowserBackendCpu;

  /// No description provided for @aiBrowserTitle.
  ///
  /// In en, this message translates to:
  /// **'A language model that runs in your browser'**
  String get aiBrowserTitle;

  /// No description provided for @aiBrowserPrivate.
  ///
  /// In en, this message translates to:
  /// **'Nothing you type leaves this device.'**
  String get aiBrowserPrivate;

  /// No description provided for @aiModelSmolLm.
  ///
  /// In en, this message translates to:
  /// **'Small and fast, answers in English only.'**
  String get aiModelSmolLm;

  /// No description provided for @aiModelQwen.
  ///
  /// In en, this message translates to:
  /// **'Also answers in German and works for the agent, but is a larger download.'**
  String get aiModelQwen;

  /// No description provided for @aiBrowserKept.
  ///
  /// In en, this message translates to:
  /// **'Downloaded once, then kept in the browser\'s cache. Runs on {backend}.'**
  String aiBrowserKept(String backend);

  /// No description provided for @aiBrowserLoad.
  ///
  /// In en, this message translates to:
  /// **'Load model ({megabytes} MB)'**
  String aiBrowserLoad(int megabytes);

  /// No description provided for @aiBrowserLoading.
  ///
  /// In en, this message translates to:
  /// **'Downloading and checking: {done} of {total} MB'**
  String aiBrowserLoading(int done, int total);

  /// No description provided for @aiBrowserLoaded.
  ///
  /// In en, this message translates to:
  /// **'Model loaded and checked by SHA-256; runs on {backend}'**
  String aiBrowserLoaded(String backend);

  /// No description provided for @aiBrowserLowMemory.
  ///
  /// In en, this message translates to:
  /// **'This device reports {gigabytes} GB of memory; the model may make the tab slow or crash it.'**
  String aiBrowserLowMemory(String gigabytes);

  /// No description provided for @aiBrowserLowMemoryIos.
  ///
  /// In en, this message translates to:
  /// **'iOS closes tabs that use much memory; the model may make this tab reload.'**
  String get aiBrowserLowMemoryIos;

  /// No description provided for @aiBrowserFailed.
  ///
  /// In en, this message translates to:
  /// **'The browser model is unavailable: {detail}'**
  String aiBrowserFailed(String detail);

  /// No description provided for @aiBrowserLoadFirst.
  ///
  /// In en, this message translates to:
  /// **'Load the model first'**
  String get aiBrowserLoadFirst;

  /// No description provided for @aiBrowserExamples.
  ///
  /// In en, this message translates to:
  /// **'Try one:'**
  String get aiBrowserExamples;

  /// No description provided for @aiModelsTitle.
  ///
  /// In en, this message translates to:
  /// **'Language models on this device'**
  String get aiModelsTitle;

  /// No description provided for @aiModelsNote.
  ///
  /// In en, this message translates to:
  /// **'Download one once, then it answers without the internet. Nothing you type leaves this device.'**
  String get aiModelsNote;

  /// No description provided for @aiModelSize.
  ///
  /// In en, this message translates to:
  /// **'{name}: {megabytes} MB'**
  String aiModelSize(String name, int megabytes);

  /// No description provided for @aiModelSizeUnknown.
  ///
  /// In en, this message translates to:
  /// **'{name}: size not known yet'**
  String aiModelSizeUnknown(String name);

  /// No description provided for @aiModelOnGraphics.
  ///
  /// In en, this message translates to:
  /// **'{name} for the graphics card'**
  String aiModelOnGraphics(String name);

  /// No description provided for @aiModelDownload.
  ///
  /// In en, this message translates to:
  /// **'Download'**
  String get aiModelDownload;

  /// No description provided for @aiModelUse.
  ///
  /// In en, this message translates to:
  /// **'Use'**
  String get aiModelUse;

  /// No description provided for @aiModelInUse.
  ///
  /// In en, this message translates to:
  /// **'In use'**
  String get aiModelInUse;

  /// No description provided for @aiModelCancel.
  ///
  /// In en, this message translates to:
  /// **'Cancel download'**
  String get aiModelCancel;

  /// No description provided for @aiModelDownloading.
  ///
  /// In en, this message translates to:
  /// **'Downloading and checking: {done} of {total} MB'**
  String aiModelDownloading(int done, String total);

  /// No description provided for @aiModelNone.
  ///
  /// In en, this message translates to:
  /// **'Download a model first'**
  String get aiModelNone;

  /// No description provided for @aiModelComing.
  ///
  /// In en, this message translates to:
  /// **'The model is still loading'**
  String get aiModelComing;

  /// No description provided for @aiModelFailedHash.
  ///
  /// In en, this message translates to:
  /// **'The download arrived damaged and was deleted. Try again.'**
  String get aiModelFailedHash;

  /// No description provided for @aiModelFailedNetwork.
  ///
  /// In en, this message translates to:
  /// **'The download did not work. Check the internet connection and try again.'**
  String get aiModelFailedNetwork;

  /// No description provided for @aiModelFailedArchive.
  ///
  /// In en, this message translates to:
  /// **'The downloaded model could not be unpacked.'**
  String get aiModelFailedArchive;

  /// No description provided for @aiModelFailedStorage.
  ///
  /// In en, this message translates to:
  /// **'The model could not be saved. There may be too little free space.'**
  String get aiModelFailedStorage;

  /// No description provided for @aiModelFailedCancelled.
  ///
  /// In en, this message translates to:
  /// **'The download was cancelled; nothing was kept.'**
  String get aiModelFailedCancelled;

  /// No description provided for @aiModelFailedUnsupported.
  ///
  /// In en, this message translates to:
  /// **'This version of the app cannot download models.'**
  String get aiModelFailedUnsupported;

  /// No description provided for @aiModeChat.
  ///
  /// In en, this message translates to:
  /// **'Chat'**
  String get aiModeChat;

  /// No description provided for @aiModeAgent.
  ///
  /// In en, this message translates to:
  /// **'Agent'**
  String get aiModeAgent;

  /// No description provided for @aiModeDictation.
  ///
  /// In en, this message translates to:
  /// **'Dictation'**
  String get aiModeDictation;

  /// No description provided for @aiAgentNote.
  ///
  /// In en, this message translates to:
  /// **'The agent reads the status of the camera, the detection and the board. It asks before every change.'**
  String get aiAgentNote;

  /// No description provided for @aiAgentPrompt.
  ///
  /// In en, this message translates to:
  /// **'Ask the agent'**
  String get aiAgentPrompt;

  /// No description provided for @aiAgentLocal.
  ///
  /// In en, this message translates to:
  /// **'{name} on this device'**
  String aiAgentLocal(String name);

  /// No description provided for @aiAgentServer.
  ///
  /// In en, this message translates to:
  /// **'the server {address}'**
  String aiAgentServer(String address);

  /// No description provided for @aiAgentNoTools.
  ///
  /// In en, this message translates to:
  /// **'The agent needs a model that can look things up and change things, and {name} cannot.'**
  String aiAgentNoTools(String name);

  /// No description provided for @aiAgentOtherModel.
  ///
  /// In en, this message translates to:
  /// **'Choose another model first'**
  String get aiAgentOtherModel;

  /// No description provided for @aiAgentUseModel.
  ///
  /// In en, this message translates to:
  /// **'Use {name}'**
  String aiAgentUseModel(String name);

  /// No description provided for @aiAgentAnsweredBy.
  ///
  /// In en, this message translates to:
  /// **'Answered by {source}'**
  String aiAgentAnsweredBy(String source);

  /// No description provided for @aiAnswersFrom.
  ///
  /// In en, this message translates to:
  /// **'Answers come from {source}.'**
  String aiAnswersFrom(String source);

  /// No description provided for @aiAgentBrowser.
  ///
  /// In en, this message translates to:
  /// **'{name} in this browser'**
  String aiAgentBrowser(String name);

  /// No description provided for @aiAgentObservantNote.
  ///
  /// In en, this message translates to:
  /// **'Here it can also change ObservANT\'s settings.'**
  String get aiAgentObservantNote;

  /// No description provided for @stopButton.
  ///
  /// In en, this message translates to:
  /// **'Stop'**
  String get stopButton;

  /// No description provided for @startButton.
  ///
  /// In en, this message translates to:
  /// **'Start'**
  String get startButton;

  /// No description provided for @retryButton.
  ///
  /// In en, this message translates to:
  /// **'Retry'**
  String get retryButton;

  /// No description provided for @openSettingsButton.
  ///
  /// In en, this message translates to:
  /// **'Open settings'**
  String get openSettingsButton;

  /// No description provided for @testPatternSource.
  ///
  /// In en, this message translates to:
  /// **'Test pattern'**
  String get testPatternSource;

  /// No description provided for @webcamSource.
  ///
  /// In en, this message translates to:
  /// **'Webcam'**
  String get webcamSource;

  /// No description provided for @thresholdLabel.
  ///
  /// In en, this message translates to:
  /// **'Threshold'**
  String get thresholdLabel;

  /// No description provided for @boardHeading.
  ///
  /// In en, this message translates to:
  /// **'Board'**
  String get boardHeading;

  /// No description provided for @statusLedLabel.
  ///
  /// In en, this message translates to:
  /// **'Status LED'**
  String get statusLedLabel;

  /// No description provided for @applyButton.
  ///
  /// In en, this message translates to:
  /// **'Apply'**
  String get applyButton;

  /// No description provided for @pulseButton.
  ///
  /// In en, this message translates to:
  /// **'Pulse 0.5 s'**
  String get pulseButton;

  /// No description provided for @offButton.
  ///
  /// In en, this message translates to:
  /// **'Off'**
  String get offButton;

  /// No description provided for @noFramesFor.
  ///
  /// In en, this message translates to:
  /// **'Running • no frames for {seconds} s'**
  String noFramesFor(int seconds);

  /// No description provided for @classCount.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 class} other{{count} classes}}'**
  String classCount(int count);

  /// No description provided for @streamDetectionOff.
  ///
  /// In en, this message translates to:
  /// **'Detection is off: {reason}'**
  String streamDetectionOff(String reason);

  /// No description provided for @streamDetectionNoModel.
  ///
  /// In en, this message translates to:
  /// **'This APK ships no detector, so nothing is detected'**
  String get streamDetectionNoModel;

  /// No description provided for @streamStarting.
  ///
  /// In en, this message translates to:
  /// **'Starting'**
  String get streamStarting;

  /// No description provided for @streamPlaying.
  ///
  /// In en, this message translates to:
  /// **'Playing'**
  String get streamPlaying;

  /// No description provided for @streamPaused.
  ///
  /// In en, this message translates to:
  /// **'Paused'**
  String get streamPaused;

  /// No description provided for @streamNoSourceWorked.
  ///
  /// In en, this message translates to:
  /// **'No video source worked (tried: {sources}). Last error: {error}'**
  String streamNoSourceWorked(String sources, String error);

  /// No description provided for @streamSourceFailed.
  ///
  /// In en, this message translates to:
  /// **'This video source does not work: {error}'**
  String streamSourceFailed(String error);

  /// No description provided for @streamCommandFailed.
  ///
  /// In en, this message translates to:
  /// **'The player did not follow: {error}'**
  String streamCommandFailed(String error);

  /// No description provided for @streamDied.
  ///
  /// In en, this message translates to:
  /// **'The picture stopped: {error}'**
  String streamDied(String error);

  /// No description provided for @cameraStopped.
  ///
  /// In en, this message translates to:
  /// **'Stopped'**
  String get cameraStopped;

  /// No description provided for @detectionFound.
  ///
  /// In en, this message translates to:
  /// **'{count} found'**
  String detectionFound(int count);

  /// No description provided for @classesAll.
  ///
  /// In en, this message translates to:
  /// **'All classes'**
  String get classesAll;

  /// Screen-reader label of the detection overlay
  ///
  /// In en, this message translates to:
  /// **'{count} found: {objects}'**
  String detectionSummary(int count, String objects);

  /// No description provided for @detectionNone.
  ///
  /// In en, this message translates to:
  /// **'Nothing found'**
  String get detectionNone;

  /// No description provided for @profilingNav.
  ///
  /// In en, this message translates to:
  /// **'Profiling'**
  String get profilingNav;

  /// No description provided for @profilingTitle.
  ///
  /// In en, this message translates to:
  /// **'Where the time goes'**
  String get profilingTitle;

  /// No description provided for @profilingHint.
  ///
  /// In en, this message translates to:
  /// **'Start recording, open the page you want to measure, then come back here and stop. The frames of this page do not count. Recording takes a little time itself. The release build contains none of this.'**
  String get profilingHint;

  /// No description provided for @profilingDebugBuild.
  ///
  /// In en, this message translates to:
  /// **'Debug build: the interface and the app\'s own code take much longer here than in the release build. Measure with flutter run --profile.'**
  String get profilingDebugBuild;

  /// No description provided for @profilingNoCore.
  ///
  /// In en, this message translates to:
  /// **'The Rust core of this build does not measure, so threads, load, operations and the camera\'s steps are missing.'**
  String get profilingNoCore;

  /// No description provided for @profilingNoCoreWeb.
  ///
  /// In en, this message translates to:
  /// **'A browser tells neither threads nor load, and no operations.'**
  String get profilingNoCoreWeb;

  /// No description provided for @profilingRecord.
  ///
  /// In en, this message translates to:
  /// **'Record'**
  String get profilingRecord;

  /// No description provided for @profilingRecordAgain.
  ///
  /// In en, this message translates to:
  /// **'Record again'**
  String get profilingRecordAgain;

  /// No description provided for @profilingStop.
  ///
  /// In en, this message translates to:
  /// **'Stop'**
  String get profilingStop;

  /// No description provided for @profilingExport.
  ///
  /// In en, this message translates to:
  /// **'Export trace'**
  String get profilingExport;

  /// No description provided for @profilingRecording.
  ///
  /// In en, this message translates to:
  /// **'Recording, {seconds} s'**
  String profilingRecording(int seconds);

  /// No description provided for @profilingRecorded.
  ///
  /// In en, this message translates to:
  /// **'Recorded {seconds} s. ui.perfetto.dev opens the exported trace.'**
  String profilingRecorded(int seconds);

  /// No description provided for @profilingCovered.
  ///
  /// In en, this message translates to:
  /// **'Single frames and camera steps are kept from the last {seconds} s only, in the trace too. The charts and the language model\'s answers cover the whole recording.'**
  String profilingCovered(int seconds);

  /// No description provided for @profilingEmpty.
  ///
  /// In en, this message translates to:
  /// **'Nothing recorded yet.'**
  String get profilingEmpty;

  /// No description provided for @profilingExportFailed.
  ///
  /// In en, this message translates to:
  /// **'The trace could not be saved: {message}'**
  String profilingExportFailed(String message);

  /// No description provided for @profilingFrames.
  ///
  /// In en, this message translates to:
  /// **'Frames drawn'**
  String get profilingFrames;

  /// No description provided for @profilingOverBudget.
  ///
  /// In en, this message translates to:
  /// **'Frames over the budget of {time}'**
  String profilingOverBudget(String time);

  /// No description provided for @profilingBudget.
  ///
  /// In en, this message translates to:
  /// **'Budget {time} at {hertz} Hz'**
  String profilingBudget(String time, int hertz);

  /// No description provided for @profilingBudgetAssumed.
  ///
  /// In en, this message translates to:
  /// **'Budget {time}, assuming {hertz} Hz'**
  String profilingBudgetAssumed(String time, int hertz);

  /// No description provided for @profilingDetectionMedian.
  ///
  /// In en, this message translates to:
  /// **'Detection per camera frame, median'**
  String get profilingDetectionMedian;

  /// No description provided for @profilingFps.
  ///
  /// In en, this message translates to:
  /// **'Camera frames through the model per second, median'**
  String get profilingFps;

  /// No description provided for @profilingFpsAtMostTwo.
  ///
  /// In en, this message translates to:
  /// **'Camera frames through the model per second, median (at most 2)'**
  String get profilingFpsAtMostTwo;

  /// No description provided for @profilingFirstToken.
  ///
  /// In en, this message translates to:
  /// **'First token, last answer'**
  String get profilingFirstToken;

  /// No description provided for @profilingTokensPerSecond.
  ///
  /// In en, this message translates to:
  /// **'Tokens per second, last answer'**
  String get profilingTokensPerSecond;

  /// No description provided for @profilingChartsHint.
  ///
  /// In en, this message translates to:
  /// **'All charts cover the same seconds, from the start of the recording. Where several values share a point, it shows the highest.'**
  String get profilingChartsHint;

  /// No description provided for @profilingAnswer.
  ///
  /// In en, this message translates to:
  /// **'The language model answers'**
  String get profilingAnswer;

  /// No description provided for @profilingFrameChart.
  ///
  /// In en, this message translates to:
  /// **'Frame times'**
  String get profilingFrameChart;

  /// No description provided for @profilingDetectionChart.
  ///
  /// In en, this message translates to:
  /// **'Detection per camera frame'**
  String get profilingDetectionChart;

  /// No description provided for @profilingSteps.
  ///
  /// In en, this message translates to:
  /// **'Time per step, in milliseconds'**
  String get profilingSteps;

  /// No description provided for @profilingStepsHint.
  ///
  /// In en, this message translates to:
  /// **'Elapsed time, waiting included. Share is how much of the recorded time the step ran. The steps run side by side on several threads, so the shares do not add up to 100 %.'**
  String get profilingStepsHint;

  /// No description provided for @profilingStep.
  ///
  /// In en, this message translates to:
  /// **'Step'**
  String get profilingStep;

  /// No description provided for @profilingCount.
  ///
  /// In en, this message translates to:
  /// **'Count'**
  String get profilingCount;

  /// No description provided for @profilingShare.
  ///
  /// In en, this message translates to:
  /// **'Share'**
  String get profilingShare;

  /// No description provided for @profilingMedian.
  ///
  /// In en, this message translates to:
  /// **'Median'**
  String get profilingMedian;

  /// No description provided for @profilingP90.
  ///
  /// In en, this message translates to:
  /// **'90th percentile'**
  String get profilingP90;

  /// No description provided for @profilingP99.
  ///
  /// In en, this message translates to:
  /// **'99th percentile'**
  String get profilingP99;

  /// No description provided for @profilingMax.
  ///
  /// In en, this message translates to:
  /// **'Longest'**
  String get profilingMax;

  /// No description provided for @profilingTotal.
  ///
  /// In en, this message translates to:
  /// **'Total'**
  String get profilingTotal;

  /// No description provided for @profilingStepUiBuild.
  ///
  /// In en, this message translates to:
  /// **'Interface: build a frame'**
  String get profilingStepUiBuild;

  /// No description provided for @profilingStepRaster.
  ///
  /// In en, this message translates to:
  /// **'Interface: draw a frame'**
  String get profilingStepRaster;

  /// No description provided for @profilingStepDetection.
  ///
  /// In en, this message translates to:
  /// **'Detection, model steps included'**
  String get profilingStepDetection;

  /// No description provided for @profilingStepAnswer.
  ///
  /// In en, this message translates to:
  /// **'Language model: whole answer'**
  String get profilingStepAnswer;

  /// No description provided for @profilingStepCapture.
  ///
  /// In en, this message translates to:
  /// **'Camera: copy the picture'**
  String get profilingStepCapture;

  /// No description provided for @profilingStepDisplay.
  ///
  /// In en, this message translates to:
  /// **'Camera: copy into the video texture'**
  String get profilingStepDisplay;

  /// No description provided for @profilingStepReadBack.
  ///
  /// In en, this message translates to:
  /// **'Model: read the picture back as pixels'**
  String get profilingStepReadBack;

  /// No description provided for @profilingStepPreprocess.
  ///
  /// In en, this message translates to:
  /// **'Model: prepare the input'**
  String get profilingStepPreprocess;

  /// No description provided for @profilingStepModel.
  ///
  /// In en, this message translates to:
  /// **'Model: run'**
  String get profilingStepModel;

  /// No description provided for @profilingStepPostprocess.
  ///
  /// In en, this message translates to:
  /// **'Model: decode the output'**
  String get profilingStepPostprocess;

  /// No description provided for @profilingStepPublish.
  ///
  /// In en, this message translates to:
  /// **'Camera: pass the result on'**
  String get profilingStepPublish;

  /// No description provided for @profilingLatency.
  ///
  /// In en, this message translates to:
  /// **'From the first copy to the app, median'**
  String get profilingLatency;

  /// No description provided for @profilingPipeline.
  ///
  /// In en, this message translates to:
  /// **'A camera frame on its way to the app'**
  String get profilingPipeline;

  /// No description provided for @profilingPipelineHint.
  ///
  /// In en, this message translates to:
  /// **'{frames, plural, =1{The only frame} other{A typical one of {frames} frames}}: {time} from the first copy to the app. Each bar starts where the one above ended. Everything before that copy is missing: camera, driver and conversion.'**
  String profilingPipelineHint(int frames, String time);

  /// No description provided for @profilingSkipped.
  ///
  /// In en, this message translates to:
  /// **'The model left out {skipped} of {captured} camera frames, because it was still busy.'**
  String profilingSkipped(int skipped, int captured);

  /// No description provided for @profilingPartCapture.
  ///
  /// In en, this message translates to:
  /// **'Copy the picture'**
  String get profilingPartCapture;

  /// No description provided for @profilingPartTexture.
  ///
  /// In en, this message translates to:
  /// **'Copy into the video texture'**
  String get profilingPartTexture;

  /// No description provided for @profilingPartWaiting.
  ///
  /// In en, this message translates to:
  /// **'Until the model starts on it'**
  String get profilingPartWaiting;

  /// No description provided for @profilingPartReadBack.
  ///
  /// In en, this message translates to:
  /// **'Read back as pixels'**
  String get profilingPartReadBack;

  /// No description provided for @profilingPartPreprocess.
  ///
  /// In en, this message translates to:
  /// **'Prepare the input'**
  String get profilingPartPreprocess;

  /// No description provided for @profilingPartModel.
  ///
  /// In en, this message translates to:
  /// **'Run the model'**
  String get profilingPartModel;

  /// No description provided for @profilingPartPostprocess.
  ///
  /// In en, this message translates to:
  /// **'Decode the output'**
  String get profilingPartPostprocess;

  /// No description provided for @profilingPartDelivery.
  ///
  /// In en, this message translates to:
  /// **'Hand it over to the app'**
  String get profilingPartDelivery;

  /// No description provided for @profilingAppCpu.
  ///
  /// In en, this message translates to:
  /// **'Processor, this app, mean of all cores'**
  String get profilingAppCpu;

  /// No description provided for @profilingCard.
  ///
  /// In en, this message translates to:
  /// **'Graphics card, all programs, mean'**
  String get profilingCard;

  /// No description provided for @profilingThreads.
  ///
  /// In en, this message translates to:
  /// **'Which threads of the app compute'**
  String get profilingThreads;

  /// No description provided for @profilingThreadsHint.
  ///
  /// In en, this message translates to:
  /// **'In percent of one processor core, over the whole recording. The code that starts a thread names it, and Linux keeps the first 15 characters.'**
  String get profilingThreadsHint;

  /// No description provided for @profilingThreadsOf.
  ///
  /// In en, this message translates to:
  /// **'{name} ({threads} threads)'**
  String profilingThreadsOf(String name, int threads);

  /// No description provided for @profilingThreadDetail.
  ///
  /// In en, this message translates to:
  /// **'{time} of CPU time in {threads, plural, =1{one thread} other{{threads} threads}}'**
  String profilingThreadDetail(String time, int threads);

  /// No description provided for @profilingUnnamedThreads.
  ///
  /// In en, this message translates to:
  /// **'Without a name'**
  String get profilingUnnamedThreads;

  /// No description provided for @profilingOtherThreads.
  ///
  /// In en, this message translates to:
  /// **'All others'**
  String get profilingOtherThreads;

  /// No description provided for @profilingLoad.
  ///
  /// In en, this message translates to:
  /// **'Load, in percent of the whole machine'**
  String get profilingLoad;

  /// No description provided for @profilingLoadApp.
  ///
  /// In en, this message translates to:
  /// **'Processor, this app'**
  String get profilingLoadApp;

  /// No description provided for @profilingLoadMachine.
  ///
  /// In en, this message translates to:
  /// **'Processor, all programs'**
  String get profilingLoadMachine;

  /// No description provided for @profilingLoadCard.
  ///
  /// In en, this message translates to:
  /// **'Graphics card, all programs'**
  String get profilingLoadCard;

  /// No description provided for @profilingMemory.
  ///
  /// In en, this message translates to:
  /// **'Memory'**
  String get profilingMemory;

  /// No description provided for @profilingMemoryApp.
  ///
  /// In en, this message translates to:
  /// **'This app'**
  String get profilingMemoryApp;

  /// No description provided for @profilingMemoryCard.
  ///
  /// In en, this message translates to:
  /// **'Graphics card, all programs'**
  String get profilingMemoryCard;

  /// No description provided for @profilingOperators.
  ///
  /// In en, this message translates to:
  /// **'Inside the detection model'**
  String get profilingOperators;

  /// No description provided for @profilingOperatorsHint.
  ///
  /// In en, this message translates to:
  /// **'Times each kind of operation in the detection model on an empty picture, over up to 20 runs after three warm-up runs. It uses the model and device set under Camera: Live. A running camera makes the times longer, so switch it off first where you can.'**
  String get profilingOperatorsHint;

  /// No description provided for @profilingOperatorsMeasure.
  ///
  /// In en, this message translates to:
  /// **'Measure'**
  String get profilingOperatorsMeasure;

  /// No description provided for @profilingOperatorsMeasuring.
  ///
  /// In en, this message translates to:
  /// **'Measuring'**
  String get profilingOperatorsMeasuring;

  /// No description provided for @profilingOperatorsBusy.
  ///
  /// In en, this message translates to:
  /// **'Stop the recording first.'**
  String get profilingOperatorsBusy;

  /// No description provided for @profilingOperatorsFailed.
  ///
  /// In en, this message translates to:
  /// **'The model could not be measured: {message}'**
  String profilingOperatorsFailed(String message);

  /// No description provided for @profilingOperatorsRun.
  ///
  /// In en, this message translates to:
  /// **'{model} on {provider}: {time} per run, the mean of {runs, plural, =1{one run} other{{runs} runs}}.'**
  String profilingOperatorsRun(
    String model,
    String provider,
    String time,
    int runs,
  );

  /// No description provided for @profilingOperatorsCard.
  ///
  /// In en, this message translates to:
  /// **'The time per run includes the wait for the graphics card. The card\'s bars show only how long the hand-over takes. The wait is in the copy back or between the operations.'**
  String get profilingOperatorsCard;

  /// No description provided for @profilingOperatorsCpu.
  ///
  /// In en, this message translates to:
  /// **'What ends in (CPU) the processor computes itself.'**
  String get profilingOperatorsCpu;

  /// No description provided for @profilingOperatorDetail.
  ///
  /// In en, this message translates to:
  /// **'{percent} % of the run, {calls, plural, =1{one call} other{{calls} calls}}'**
  String profilingOperatorDetail(String percent, int calls);

  /// No description provided for @profilingOtherOperators.
  ///
  /// In en, this message translates to:
  /// **'All other kinds'**
  String get profilingOtherOperators;

  /// No description provided for @profilingBetweenOperators.
  ///
  /// In en, this message translates to:
  /// **'Between the operations'**
  String get profilingBetweenOperators;

  /// No description provided for @profilingBetweenOperatorsDetail.
  ///
  /// In en, this message translates to:
  /// **'What ONNX Runtime does around them'**
  String get profilingBetweenOperatorsDetail;

  /// No description provided for @profilingBetweenOperatorsCard.
  ///
  /// In en, this message translates to:
  /// **'What ONNX Runtime does around them, here also the wait for the card'**
  String get profilingBetweenOperatorsCard;

  /// No description provided for @profilingNodes.
  ///
  /// In en, this message translates to:
  /// **'The longest single calls'**
  String get profilingNodes;

  /// No description provided for @appVersion.
  ///
  /// In en, this message translates to:
  /// **'Version {version}'**
  String appVersion(String version);

  /// No description provided for @appNewVersion.
  ///
  /// In en, this message translates to:
  /// **'Version {version} is out'**
  String appNewVersion(String version);

  /// No description provided for @appCheckForVersions.
  ///
  /// In en, this message translates to:
  /// **'Look for new versions'**
  String get appCheckForVersions;

  /// No description provided for @appCheckForVersionsHint.
  ///
  /// In en, this message translates to:
  /// **'Asks GitHub when you open this page. GitHub then sees your IP address, as with any page you visit.'**
  String get appCheckForVersionsHint;

  /// No description provided for @cameraPreparingModel.
  ///
  /// In en, this message translates to:
  /// **'Preparing the model. The first start on a graphics card can take several minutes.'**
  String get cameraPreparingModel;

  /// Shown instead of the app when its Rust library does not load
  ///
  /// In en, this message translates to:
  /// **'OmniAccelerANT cannot start: part of the program is missing or damaged.'**
  String get startBroken;

  /// No description provided for @startInstallAgain.
  ///
  /// In en, this message translates to:
  /// **'Please install the app again.'**
  String get startInstallAgain;

  /// No description provided for @startCopyDetails.
  ///
  /// In en, this message translates to:
  /// **'Copy technical details'**
  String get startCopyDetails;

  /// No description provided for @errorReport.
  ///
  /// In en, this message translates to:
  /// **'Error report'**
  String get errorReport;

  /// No description provided for @errorReportHint.
  ///
  /// In en, this message translates to:
  /// **'When something goes wrong, the app notes the time, its version, the system and the place in the program. Questions, answers, file names and keys are never in it. The report stays on this device.'**
  String get errorReportHint;

  /// No description provided for @errorReportEmpty.
  ///
  /// In en, this message translates to:
  /// **'No errors so far.'**
  String get errorReportEmpty;

  /// No description provided for @errorReportCopy.
  ///
  /// In en, this message translates to:
  /// **'Copy'**
  String get errorReportCopy;

  /// No description provided for @errorReportDelete.
  ///
  /// In en, this message translates to:
  /// **'Delete'**
  String get errorReportDelete;
}

class _AppLocalizationsDelegate
    extends LocalizationsDelegate<AppLocalizations> {
  const _AppLocalizationsDelegate();

  @override
  Future<AppLocalizations> load(Locale locale) {
    return SynchronousFuture<AppLocalizations>(lookupAppLocalizations(locale));
  }

  @override
  bool isSupported(Locale locale) =>
      <String>['de', 'en'].contains(locale.languageCode);

  @override
  bool shouldReload(_AppLocalizationsDelegate old) => false;
}

AppLocalizations lookupAppLocalizations(Locale locale) {
  // Lookup logic when only language code is specified.
  switch (locale.languageCode) {
    case 'de':
      return AppLocalizationsDe();
    case 'en':
      return AppLocalizationsEn();
  }

  throw FlutterError(
    'AppLocalizations.delegate failed to load unsupported locale "$locale". This is likely '
    'an issue with the localizations generation tool. Please file an issue '
    'on GitHub with a reproducible sample app and the gen-l10n configuration '
    'that was used.',
  );
}
