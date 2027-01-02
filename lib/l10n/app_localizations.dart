// ignore_for_file: deprecated_member_use
import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:material_ui/material_ui.dart' show GlobalMaterialLocalizations;
import 'package:intl/intl.dart' as intl;

import 'app_localizations_de.dart';
import 'app_localizations_en.dart';
import 'app_localizations_fr.dart';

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
    Locale('fr'),
  ];

  /// No description provided for @imageDetectionNativeHint.
  ///
  /// In en, this message translates to:
  /// **'Choose an image file. It stays on this device: the Rust core detects here.'**
  String get imageDetectionNativeHint;

  /// No description provided for @imageDetectionNativeSummary.
  ///
  /// In en, this message translates to:
  /// **'{count} found in {time} by the Rust core'**
  String imageDetectionNativeSummary(int count, String time);

  /// No description provided for @dictationSpeak.
  ///
  /// In en, this message translates to:
  /// **'Speak instead of typing'**
  String get dictationSpeak;

  /// No description provided for @dictationStop.
  ///
  /// In en, this message translates to:
  /// **'Stop listening'**
  String get dictationStop;

  /// No description provided for @dictationListening.
  ///
  /// In en, this message translates to:
  /// **'The microphone is listening. Press it again when you have finished.'**
  String get dictationListening;

  /// No description provided for @dictationWriting.
  ///
  /// In en, this message translates to:
  /// **'Writing down your words…'**
  String get dictationWriting;

  /// No description provided for @dictationModel.
  ///
  /// In en, this message translates to:
  /// **'To write down what you say, the app downloads {megabytes} MB once. Your voice never leaves this computer.'**
  String dictationModel(int megabytes);

  /// No description provided for @dictationNotNow.
  ///
  /// In en, this message translates to:
  /// **'Not now'**
  String get dictationNotNow;

  /// No description provided for @dictationReady.
  ///
  /// In en, this message translates to:
  /// **'Ready. Press the microphone and speak.'**
  String get dictationReady;

  /// No description provided for @dictationNothing.
  ///
  /// In en, this message translates to:
  /// **'Nothing could be understood. Try again, a little closer to the microphone.'**
  String get dictationNothing;

  /// No description provided for @dictationNoMicrophone.
  ///
  /// In en, this message translates to:
  /// **'The app finds no microphone. Connect one, then press again.'**
  String get dictationNoMicrophone;

  /// No description provided for @dictationNotAllowed.
  ///
  /// In en, this message translates to:
  /// **'The app may not use your microphone. Allow it in your computer\'s settings, then press again.'**
  String get dictationNotAllowed;

  /// No description provided for @dictationNoProgram.
  ///
  /// In en, this message translates to:
  /// **'The app needs two more programs to listen. Install pulseaudio-utils and ffmpeg, then press again.'**
  String get dictationNoProgram;

  /// No description provided for @dictationFailed.
  ///
  /// In en, this message translates to:
  /// **'Your words could not be written down. Try again.'**
  String get dictationFailed;

  /// No description provided for @imageDetectionHint.
  ///
  /// In en, this message translates to:
  /// **'Pick an image or drop one on the page. It stays in this browser: the model runs here.'**
  String get imageDetectionHint;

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

  /// No description provided for @cameraModeLive.
  ///
  /// In en, this message translates to:
  /// **'Live'**
  String get cameraModeLive;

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

  /// Label of the field for the detector's model file.
  ///
  /// In en, this message translates to:
  /// **'Path of an ONNX model'**
  String get detectionModelPath;

  /// Shown in the empty field of detectionModelPath.
  ///
  /// In en, this message translates to:
  /// **'Empty: the model that comes with the app'**
  String get detectionModelPathHint;

  /// Tooltip of the button that looks for cameras again.
  ///
  /// In en, this message translates to:
  /// **'Refresh cameras'**
  String get streamRefreshCameras;

  /// Button that starts the phone's camera; element is a GStreamer name.
  ///
  /// In en, this message translates to:
  /// **'Camera ({element})'**
  String streamCamera(String element);

  /// Button that lets the phone choose the camera.
  ///
  /// In en, this message translates to:
  /// **'Any camera'**
  String get streamAnyCamera;

  /// No description provided for @deviceDesktopOnly.
  ///
  /// In en, this message translates to:
  /// **'The link to the board is built for the desktop app on Linux and Windows. This build has no serial port.'**
  String get deviceDesktopOnly;

  /// No description provided for @deviceWebSerialMissing.
  ///
  /// In en, this message translates to:
  /// **'This browser has no Web Serial. Open the page in Chromium, Chrome or Edge, over HTTPS or on localhost; Firefox and Safari cannot reach the board.'**
  String get deviceWebSerialMissing;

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

  /// No description provided for @aiWhoAnswers.
  ///
  /// In en, this message translates to:
  /// **'Who should answer?'**
  String get aiWhoAnswers;

  /// No description provided for @aiSourceServer.
  ///
  /// In en, this message translates to:
  /// **'A server'**
  String get aiSourceServer;

  /// No description provided for @aiSourceDevice.
  ///
  /// In en, this message translates to:
  /// **'This device'**
  String get aiSourceDevice;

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

  /// No description provided for @aiServerOtherModel.
  ///
  /// In en, this message translates to:
  /// **'Enter another model that this server runs.'**
  String get aiServerOtherModel;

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

  /// No description provided for @aiAnswerSchema.
  ///
  /// In en, this message translates to:
  /// **'JSON schema (empty: free text)'**
  String get aiAnswerSchema;

  /// Shown above the chat when a generation fails.
  ///
  /// In en, this message translates to:
  /// **'The model failed: {detail}'**
  String aiError(String detail);

  /// No description provided for @aiSettingsUnread.
  ///
  /// In en, this message translates to:
  /// **'Your saved settings could not be read. The defaults apply now.'**
  String get aiSettingsUnread;

  /// No description provided for @aiSettingsUnsaved.
  ///
  /// In en, this message translates to:
  /// **'This change could not be saved. It holds until you close the app.'**
  String get aiSettingsUnsaved;

  /// Shown in the browser when a file of the page itself does not arrive as a question is asked.
  ///
  /// In en, this message translates to:
  /// **'A part of this page did not load; ask again, or reload the page.'**
  String get aiErrorPagePart;

  /// Shown when ONNX Runtime GenAI is missing (kind library_unavailable).
  ///
  /// In en, this message translates to:
  /// **'This version cannot run a model itself; use a server.'**
  String get aiErrorLibrary;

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
  /// **'Also answers in German. Small, often wrong. Larger download.'**
  String get aiModelQwen;

  /// No description provided for @aiModelLargerQwen.
  ///
  /// In en, this message translates to:
  /// **'Better answers, also in German. Wrong less often, but slower. Needs 2.2 GB of memory.'**
  String get aiModelLargerQwen;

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

  /// No description provided for @aiModelsOnce.
  ///
  /// In en, this message translates to:
  /// **'Download one once, then it answers without the internet. Nothing you type leaves this device.'**
  String get aiModelsOnce;

  /// No description provided for @aiModelSize.
  ///
  /// In en, this message translates to:
  /// **'{name}: {megabytes} MB'**
  String aiModelSize(String name, int megabytes);

  /// No description provided for @aiModelOnGraphics.
  ///
  /// In en, this message translates to:
  /// **'{name} for the graphics card'**
  String aiModelOnGraphics(String name);

  /// No description provided for @aiModelRecommended.
  ///
  /// In en, this message translates to:
  /// **'Recommended'**
  String get aiModelRecommended;

  /// No description provided for @aiModelComing.
  ///
  /// In en, this message translates to:
  /// **'The model is still loading'**
  String get aiModelComing;

  /// No description provided for @aiModelUnpacking.
  ///
  /// In en, this message translates to:
  /// **'Unpacking the model'**
  String get aiModelUnpacking;

  /// No description provided for @aiModelEnds.
  ///
  /// In en, this message translates to:
  /// **'Ending the download'**
  String get aiModelEnds;

  /// No description provided for @aiModelWaits.
  ///
  /// In en, this message translates to:
  /// **'The app finishes the download of the other model first, then this one.'**
  String get aiModelWaits;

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
  /// **'The downloaded model could not be unpacked. Perhaps too little space is free. Make room and try again.'**
  String get aiModelFailedArchive;

  /// No description provided for @aiModelFailedStorage.
  ///
  /// In en, this message translates to:
  /// **'The model could not be saved. Perhaps too little space is free. Make room and try again.'**
  String get aiModelFailedStorage;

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

  /// No description provided for @aiExampleFrance.
  ///
  /// In en, this message translates to:
  /// **'What is the capital of France?'**
  String get aiExampleFrance;

  /// No description provided for @aiExampleHaiku.
  ///
  /// In en, this message translates to:
  /// **'Write a haiku about a cat watching the snow.'**
  String get aiExampleHaiku;

  /// No description provided for @aiExampleNetwork.
  ///
  /// In en, this message translates to:
  /// **'Explain in two sentences what a neural network is.'**
  String get aiExampleNetwork;

  /// No description provided for @aiAgentExampleCamera.
  ///
  /// In en, this message translates to:
  /// **'Is the camera running?'**
  String get aiAgentExampleCamera;

  /// No description provided for @aiAgentExampleSeen.
  ///
  /// In en, this message translates to:
  /// **'What did the detector see last?'**
  String get aiAgentExampleSeen;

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

  /// No description provided for @aiAgentNothingLookedUp.
  ///
  /// In en, this message translates to:
  /// **'The model did not look anything up. The answer may be made up.'**
  String get aiAgentNothingLookedUp;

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

  /// No description provided for @cameraNoClassNames.
  ///
  /// In en, this message translates to:
  /// **'The names of what the model finds are missing: {reason}'**
  String cameraNoClassNames(String reason);

  /// No description provided for @cameraEndedEarly.
  ///
  /// In en, this message translates to:
  /// **'It ended before the first picture. Check the camera and the path of the model.'**
  String get cameraEndedEarly;

  /// No description provided for @cameraNotReady.
  ///
  /// In en, this message translates to:
  /// **'The picture is not ready yet. Press Start again in a moment.'**
  String get cameraNotReady;

  /// No description provided for @cameraNoTexture.
  ///
  /// In en, this message translates to:
  /// **'The app cannot show a picture on this computer: {reason}'**
  String cameraNoTexture(String reason);

  /// No description provided for @cameraListFailed.
  ///
  /// In en, this message translates to:
  /// **'Looking for cameras failed: {reason}'**
  String cameraListFailed(String reason);

  /// No description provided for @cameraNoneFound.
  ///
  /// In en, this message translates to:
  /// **'No camera found. Plug one in and choose Webcam again, or press Start for the test pattern.'**
  String get cameraNoneFound;

  /// No description provided for @cameraStartHint.
  ///
  /// In en, this message translates to:
  /// **'Press Start. The picture appears here, with a box around everything the model finds.'**
  String get cameraStartHint;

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

  /// No description provided for @aiModeFiles.
  ///
  /// In en, this message translates to:
  /// **'Files'**
  String get aiModeFiles;

  /// No description provided for @filesStartTitle.
  ///
  /// In en, this message translates to:
  /// **'Ask your own files'**
  String get filesStartTitle;

  /// No description provided for @filesStartWhat.
  ///
  /// In en, this message translates to:
  /// **'Choose a folder, and you can ask what its documents say. Nothing of it leaves this computer.'**
  String get filesStartWhat;

  /// No description provided for @filesChooseFolder.
  ///
  /// In en, this message translates to:
  /// **'Choose a folder'**
  String get filesChooseFolder;

  /// No description provided for @filesPath.
  ///
  /// In en, this message translates to:
  /// **'Or type the path of a folder'**
  String get filesPath;

  /// No description provided for @filesPathHelp.
  ///
  /// In en, this message translates to:
  /// **'A folder in your network works too.'**
  String get filesPathHelp;

  /// No description provided for @filesTakePath.
  ///
  /// In en, this message translates to:
  /// **'Take this folder'**
  String get filesTakePath;

  /// No description provided for @filesCountsFirst.
  ///
  /// In en, this message translates to:
  /// **'The app counts first. Then you decide what it reads.'**
  String get filesCountsFirst;

  /// No description provided for @filesCounting.
  ///
  /// In en, this message translates to:
  /// **'Counting the files in “{name}”: {count} so far'**
  String filesCounting(String name, int count);

  /// No description provided for @filesStop.
  ///
  /// In en, this message translates to:
  /// **'Stop'**
  String get filesStop;

  /// No description provided for @filesPause.
  ///
  /// In en, this message translates to:
  /// **'Pause'**
  String get filesPause;

  /// No description provided for @filesGoOn.
  ///
  /// In en, this message translates to:
  /// **'Go on'**
  String get filesGoOn;

  /// No description provided for @filesTryAgain.
  ///
  /// In en, this message translates to:
  /// **'Try again'**
  String get filesTryAgain;

  /// No description provided for @filesLookAgain.
  ///
  /// In en, this message translates to:
  /// **'Look for new files'**
  String get filesLookAgain;

  /// No description provided for @filesCountAgain.
  ///
  /// In en, this message translates to:
  /// **'Count again'**
  String get filesCountAgain;

  /// No description provided for @filesHeld.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =0{“{name}” holds no files.} =1{“{name}” holds 1 file.} other{“{name}” holds {count} files.}}'**
  String filesHeld(String name, int count);

  /// No description provided for @filesReadable.
  ///
  /// In en, this message translates to:
  /// **'The app can read'**
  String get filesReadable;

  /// No description provided for @filesNotReadable.
  ///
  /// In en, this message translates to:
  /// **'The app cannot read'**
  String get filesNotReadable;

  /// No description provided for @filesByNameStill.
  ///
  /// In en, this message translates to:
  /// **'You still find these by their names.'**
  String get filesByNameStill;

  /// No description provided for @filesNothingReadable.
  ///
  /// In en, this message translates to:
  /// **'There is nothing in it that the app can read.'**
  String get filesNothingReadable;

  /// No description provided for @filesShut.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 folder in it could not be opened. Your account may not be allowed to.} other{{count} folders in it could not be opened. Your account may not be allowed to.}}'**
  String filesShut(int count);

  /// No description provided for @filesKindPdf.
  ///
  /// In en, this message translates to:
  /// **'PDF documents'**
  String get filesKindPdf;

  /// No description provided for @filesKindOffice.
  ///
  /// In en, this message translates to:
  /// **'Word, Excel and other office files'**
  String get filesKindOffice;

  /// No description provided for @filesKindText.
  ///
  /// In en, this message translates to:
  /// **'Text files'**
  String get filesKindText;

  /// No description provided for @filesKindMail.
  ///
  /// In en, this message translates to:
  /// **'Saved e-mails'**
  String get filesKindMail;

  /// No description provided for @filesKindBook.
  ///
  /// In en, this message translates to:
  /// **'E-books'**
  String get filesKindBook;

  /// No description provided for @filesKindData.
  ///
  /// In en, this message translates to:
  /// **'Tables and lists as text'**
  String get filesKindData;

  /// No description provided for @filesKindPhoto.
  ///
  /// In en, this message translates to:
  /// **'Photos'**
  String get filesKindPhoto;

  /// No description provided for @filesKindSound.
  ///
  /// In en, this message translates to:
  /// **'Sound recordings'**
  String get filesKindSound;

  /// No description provided for @filesKindFilm.
  ///
  /// In en, this message translates to:
  /// **'Videos'**
  String get filesKindFilm;

  /// No description provided for @filesKindOther.
  ///
  /// In en, this message translates to:
  /// **'Other files'**
  String get filesKindOther;

  /// No description provided for @filesWhyWaiting.
  ///
  /// In en, this message translates to:
  /// **'Not read yet'**
  String get filesWhyWaiting;

  /// No description provided for @filesWhyEmpty.
  ///
  /// In en, this message translates to:
  /// **'There is no text in them'**
  String get filesWhyEmpty;

  /// No description provided for @filesWhyScan.
  ///
  /// In en, this message translates to:
  /// **'Scanned pages, not read yet: they are only pictures'**
  String get filesWhyScan;

  /// No description provided for @filesWhySomePages.
  ///
  /// In en, this message translates to:
  /// **'Read, except for some pages that are only pictures'**
  String get filesWhySomePages;

  /// No description provided for @filesWhyLater.
  ///
  /// In en, this message translates to:
  /// **'Photos, sound and videos: the app reads only text'**
  String get filesWhyLater;

  /// No description provided for @filesWhyUnsupported.
  ///
  /// In en, this message translates to:
  /// **'The app does not know this kind of file'**
  String get filesWhyUnsupported;

  /// No description provided for @filesWhyTooLarge.
  ///
  /// In en, this message translates to:
  /// **'Too large'**
  String get filesWhyTooLarge;

  /// No description provided for @filesWhyLocked.
  ///
  /// In en, this message translates to:
  /// **'Locked with a password. Save them without one, and they are read.'**
  String get filesWhyLocked;

  /// No description provided for @filesWhyTooSlow.
  ///
  /// In en, this message translates to:
  /// **'Reading them took too long'**
  String get filesWhyTooSlow;

  /// No description provided for @filesWhyDenied.
  ///
  /// In en, this message translates to:
  /// **'You are not allowed to open them with your account'**
  String get filesWhyDenied;

  /// No description provided for @filesWhyCrashed.
  ///
  /// In en, this message translates to:
  /// **'The app closed three times while reading them, so it leaves them out'**
  String get filesWhyCrashed;

  /// No description provided for @filesWhyBroken.
  ///
  /// In en, this message translates to:
  /// **'Damaged'**
  String get filesWhyBroken;

  /// No description provided for @filesWhyFailed.
  ///
  /// In en, this message translates to:
  /// **'The app could not read them'**
  String get filesWhyFailed;

  /// No description provided for @filesFigures.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 file, {size}} other{{count} files, {size}}}'**
  String filesFigures(int count, String size);

  /// No description provided for @filesUnderMb.
  ///
  /// In en, this message translates to:
  /// **'less than 1 MB'**
  String get filesUnderMb;

  /// No description provided for @filesMb.
  ///
  /// In en, this message translates to:
  /// **'{size} MB'**
  String filesMb(String size);

  /// No description provided for @filesGb.
  ///
  /// In en, this message translates to:
  /// **'{size} GB'**
  String filesGb(String size);

  /// No description provided for @filesTb.
  ///
  /// In en, this message translates to:
  /// **'{size} TB'**
  String filesTb(String size);

  /// No description provided for @filesCount.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 file} other{{count} files}}'**
  String filesCount(int count);

  /// No description provided for @filesRoom.
  ///
  /// In en, this message translates to:
  /// **'For the search the app keeps about {needed} on this computer; {free} are free.'**
  String filesRoom(String needed, String free);

  /// No description provided for @filesRoomUnknown.
  ///
  /// In en, this message translates to:
  /// **'For the search the app keeps about {needed} on this computer.'**
  String filesRoomUnknown(String needed);

  /// No description provided for @filesRoomShort.
  ///
  /// In en, this message translates to:
  /// **'That is not enough room. Free some space first, or leave folders out.'**
  String get filesRoomShort;

  /// No description provided for @filesCrowded.
  ///
  /// In en, this message translates to:
  /// **'Very large folders'**
  String get filesCrowded;

  /// No description provided for @filesCrowdedWhat.
  ///
  /// In en, this message translates to:
  /// **'Thousands of files of one kind, such as manuals, can bury your own papers. Kept apart, they come last among the finds.'**
  String get filesCrowdedWhat;

  /// No description provided for @filesReadToo.
  ///
  /// In en, this message translates to:
  /// **'Read “{folder}”'**
  String filesReadToo(String folder);

  /// No description provided for @filesApart.
  ///
  /// In en, this message translates to:
  /// **'Keep it apart'**
  String get filesApart;

  /// No description provided for @filesApartWhole.
  ///
  /// In en, this message translates to:
  /// **'Keep this whole folder apart'**
  String get filesApartWhole;

  /// No description provided for @filesLeaveOut.
  ///
  /// In en, this message translates to:
  /// **'Leave folders out'**
  String get filesLeaveOut;

  /// No description provided for @filesLeaveOutWhat.
  ///
  /// In en, this message translates to:
  /// **'Remove the tick from what the app should not read.'**
  String get filesLeaveOutWhat;

  /// No description provided for @filesDoNotRead.
  ///
  /// In en, this message translates to:
  /// **'Do not read'**
  String get filesDoNotRead;

  /// No description provided for @filesRead.
  ///
  /// In en, this message translates to:
  /// **'Read now'**
  String get filesRead;

  /// No description provided for @filesReadsNothingYet.
  ///
  /// In en, this message translates to:
  /// **'So far no file was opened.'**
  String get filesReadsNothingYet;

  /// No description provided for @filesReading.
  ///
  /// In en, this message translates to:
  /// **'Reading: {done} of {total} files'**
  String filesReading(int done, int total);

  /// No description provided for @filesOpening.
  ///
  /// In en, this message translates to:
  /// **'Fetching what the app has read'**
  String get filesOpening;

  /// No description provided for @filesReadingSoon.
  ///
  /// In en, this message translates to:
  /// **'The reading begins'**
  String get filesReadingSoon;

  /// No description provided for @filesUnderstandingSoon.
  ///
  /// In en, this message translates to:
  /// **'Tidying up first, then preparing the search by meaning'**
  String get filesUnderstandingSoon;

  /// No description provided for @filesResting.
  ///
  /// In en, this message translates to:
  /// **'Paused after {done} of {total} files'**
  String filesResting(int done, int total);

  /// No description provided for @filesGoesOn.
  ///
  /// In en, this message translates to:
  /// **'You can do something else meanwhile. After a restart the app goes on by itself.'**
  String get filesGoesOn;

  /// No description provided for @filesSecondsLeft.
  ///
  /// In en, this message translates to:
  /// **'less than a minute left'**
  String get filesSecondsLeft;

  /// No description provided for @filesMinutesLeft.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{about 1 minute left} other{about {count} minutes left}}'**
  String filesMinutesLeft(int count);

  /// No description provided for @filesHoursLeft.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{about 1 hour left} other{about {count} hours left}}'**
  String filesHoursLeft(int count);

  /// No description provided for @filesDaysLeft.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{about 1 day left} other{about {count} days left}}'**
  String filesDaysLeft(int count);

  /// No description provided for @filesStopped.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{You ended the reading. 1 file is still unread.} other{You ended the reading. {count} files are still unread.}}'**
  String filesStopped(int count);

  /// No description provided for @filesTooNew.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 file is brand new or in use. The app waits until it is complete and tries again in 3 minutes.} other{{count} files are brand new or in use. The app waits until they are complete and tries again in 3 minutes.}}'**
  String filesTooNew(int count);

  /// No description provided for @filesLeftAlone.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 file could not be read. Another program may be using it.} other{{count} files could not be read. Another program may be using them.}}'**
  String filesLeftAlone(int count);

  /// No description provided for @filesReadOn.
  ///
  /// In en, this message translates to:
  /// **'Read on'**
  String get filesReadOn;

  /// No description provided for @filesAway.
  ///
  /// In en, this message translates to:
  /// **'“{name}” cannot be reached right now. Is the drive plugged in and the other computer on? Nothing is lost, and the app goes on when the folder is back.'**
  String filesAway(String name);

  /// No description provided for @filesAwayIdle.
  ///
  /// In en, this message translates to:
  /// **'“{name}” cannot be reached right now. Is the drive plugged in and the other computer on? Nothing is lost; try again when the folder is back.'**
  String filesAwayIdle(String name);

  /// No description provided for @filesStuck.
  ///
  /// In en, this message translates to:
  /// **'Some files hold the app up. Close the app and open it again, then it reads the rest.'**
  String get filesStuck;

  /// No description provided for @filesUnderstanding.
  ///
  /// In en, this message translates to:
  /// **'Preparing the search by meaning: {done} of {total} pieces of text'**
  String filesUnderstanding(int done, int total);

  /// No description provided for @filesUnderstandingRests.
  ///
  /// In en, this message translates to:
  /// **'Preparing is paused after {done} of {total} pieces of text'**
  String filesUnderstandingRests(int done, int total);

  /// No description provided for @filesErasing.
  ///
  /// In en, this message translates to:
  /// **'Erasing what the app read in the removed folder'**
  String get filesErasing;

  /// No description provided for @filesEmptyNow.
  ///
  /// In en, this message translates to:
  /// **'“{name}” looks empty. Perhaps the drive is not plugged in. The app keeps what it read.'**
  String filesEmptyNow(String name);

  /// No description provided for @filesManyGone.
  ///
  /// In en, this message translates to:
  /// **'{missing} of {known} files in “{name}” are gone. The app keeps what it read until you say that this is right.'**
  String filesManyGone(String name, int missing, int known);

  /// No description provided for @filesCountCut.
  ///
  /// In en, this message translates to:
  /// **'The count of “{name}” did not end, so files may be missing.'**
  String filesCountCut(String name);

  /// No description provided for @filesReallyGone.
  ///
  /// In en, this message translates to:
  /// **'They are really gone'**
  String get filesReallyGone;

  /// No description provided for @filesAsk.
  ///
  /// In en, this message translates to:
  /// **'What do you want to know?'**
  String get filesAsk;

  /// No description provided for @filesAskExample.
  ///
  /// In en, this message translates to:
  /// **'For example: When does my car insurance end?'**
  String get filesAskExample;

  /// No description provided for @filesSearching.
  ///
  /// In en, this message translates to:
  /// **'Searching your files'**
  String get filesSearching;

  /// No description provided for @filesWriting.
  ///
  /// In en, this message translates to:
  /// **'The answer is being written'**
  String get filesWriting;

  /// No description provided for @filesStepSearch.
  ///
  /// In en, this message translates to:
  /// **'Searched again'**
  String get filesStepSearch;

  /// No description provided for @filesStepCount.
  ///
  /// In en, this message translates to:
  /// **'Counted'**
  String get filesStepCount;

  /// No description provided for @filesStepList.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 file listed} other{{count} files listed, the oldest first}}'**
  String filesStepList(int count);

  /// No description provided for @filesStepNewest.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =0{The newest file first} =1{The newest file first} other{The newest of {count} files first}}'**
  String filesStepNewest(int count);

  /// No description provided for @filesStepOldest.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =0{The oldest file first} =1{The oldest file first} other{The oldest of {count} files first}}'**
  String filesStepOldest(int count);

  /// No description provided for @filesStepReadOn.
  ///
  /// In en, this message translates to:
  /// **'Read on in source {number}'**
  String filesStepReadOn(int number);

  /// No description provided for @filesStepAbout.
  ///
  /// In en, this message translates to:
  /// **'{step}: {about}'**
  String filesStepAbout(String step, String about);

  /// No description provided for @filesSources.
  ///
  /// In en, this message translates to:
  /// **'Found in these files'**
  String get filesSources;

  /// No description provided for @filesSource.
  ///
  /// In en, this message translates to:
  /// **'Source {number}'**
  String filesSource(int number);

  /// No description provided for @filesPage.
  ///
  /// In en, this message translates to:
  /// **'page {page}'**
  String filesPage(int page);

  /// No description provided for @filesAlso.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 more file says the same} other{{count} more files say the same}}'**
  String filesAlso(int count);

  /// No description provided for @filesOpen.
  ///
  /// In en, this message translates to:
  /// **'Open'**
  String get filesOpen;

  /// No description provided for @filesShowFolder.
  ///
  /// In en, this message translates to:
  /// **'Show folder'**
  String get filesShowFolder;

  /// No description provided for @filesMore.
  ///
  /// In en, this message translates to:
  /// **'Show more'**
  String get filesMore;

  /// No description provided for @filesLess.
  ///
  /// In en, this message translates to:
  /// **'Show less'**
  String get filesLess;

  /// No description provided for @filesNameFits.
  ///
  /// In en, this message translates to:
  /// **'Only the name of these files fits'**
  String get filesNameFits;

  /// No description provided for @filesFitUnread.
  ///
  /// In en, this message translates to:
  /// **'These files fit, but they are not read'**
  String get filesFitUnread;

  /// No description provided for @filesNothing.
  ///
  /// In en, this message translates to:
  /// **'The app found nothing in your files that fits. Try other words, or a shorter question.'**
  String get filesNothing;

  /// No description provided for @filesStillReading.
  ///
  /// In en, this message translates to:
  /// **'It has not read everything yet, so ask again later.'**
  String get filesStillReading;

  /// No description provided for @filesReadSince.
  ///
  /// In en, this message translates to:
  /// **'It has read more since your question, so ask again.'**
  String get filesReadSince;

  /// No description provided for @filesSilent.
  ///
  /// In en, this message translates to:
  /// **'The model wrote no answer. Ask in other words, or look in the files below.'**
  String get filesSilent;

  /// No description provided for @filesUnproven.
  ///
  /// In en, this message translates to:
  /// **'The model names no source for this. Check it in the files below.'**
  String get filesUnproven;

  /// No description provided for @filesCut.
  ///
  /// In en, this message translates to:
  /// **'The answer is cut off here.'**
  String get filesCut;

  /// No description provided for @filesMarked.
  ///
  /// In en, this message translates to:
  /// **'Marked: {text} – end of the mark.'**
  String filesMarked(String text);

  /// No description provided for @filesCompare.
  ///
  /// In en, this message translates to:
  /// **'Compare the answer with what is marked below.'**
  String get filesCompare;

  /// No description provided for @filesBest.
  ///
  /// In en, this message translates to:
  /// **'Check these files yourself'**
  String get filesBest;

  /// No description provided for @filesOthers.
  ///
  /// In en, this message translates to:
  /// **'Other places found'**
  String get filesOthers;

  /// No description provided for @filesNotInSources.
  ///
  /// In en, this message translates to:
  /// **'The model had named something that is in none of the passages it read.'**
  String get filesNotInSources;

  /// No description provided for @filesFromOrders.
  ///
  /// In en, this message translates to:
  /// **'The model\'s answer came from a line that looks like an order to a language model.'**
  String get filesFromOrders;

  /// No description provided for @filesOtherFits.
  ///
  /// In en, this message translates to:
  /// **'Another place may fit your question better than the one the model used.'**
  String get filesOtherFits;

  /// No description provided for @filesWithheld.
  ///
  /// In en, this message translates to:
  /// **'Left out because they hold commands for a language model: {names}'**
  String filesWithheld(String names);

  /// No description provided for @filesWordsOnly.
  ///
  /// In en, this message translates to:
  /// **'The search by meaning does not answer just now, so the app looked for your words only.'**
  String get filesWordsOnly;

  /// No description provided for @filesWordsOnlyYet.
  ///
  /// In en, this message translates to:
  /// **'The search by meaning is not prepared yet. Until then the app looks for your words.'**
  String get filesWordsOnlyYet;

  /// No description provided for @filesModelNext.
  ///
  /// In en, this message translates to:
  /// **'Your files are ready. To answer, the app still needs a language model.'**
  String get filesModelNext;

  /// No description provided for @filesModelElsewhere.
  ///
  /// In en, this message translates to:
  /// **'The chosen model runs on another computer. Your files are only for a model on this one, so choose one here.'**
  String get filesModelElsewhere;

  /// No description provided for @filesCountsAlone.
  ///
  /// In en, this message translates to:
  /// **'The app counts and lists your files without a model, for example: How many invoices are from 2024?'**
  String get filesCountsAlone;

  /// No description provided for @filesNeedsModel.
  ///
  /// In en, this message translates to:
  /// **'To answer this, the app needs a language model on this computer. Choose one under the conversation.'**
  String get filesNeedsModel;

  /// No description provided for @filesModelThere.
  ///
  /// In en, this message translates to:
  /// **'Now there is a language model. Ask the question again.'**
  String get filesModelThere;

  /// No description provided for @filesFolders.
  ///
  /// In en, this message translates to:
  /// **'Your folders'**
  String get filesFolders;

  /// No description provided for @filesReadSoFar.
  ///
  /// In en, this message translates to:
  /// **'{read} of {total} files read'**
  String filesReadSoFar(int read, int total);

  /// No description provided for @filesLookedAt.
  ///
  /// In en, this message translates to:
  /// **'Last counted on {date}'**
  String filesLookedAt(String date);

  /// No description provided for @filesAddAnother.
  ///
  /// In en, this message translates to:
  /// **'Add a folder'**
  String get filesAddAnother;

  /// No description provided for @filesNothingNew.
  ///
  /// In en, this message translates to:
  /// **'There is nothing new to read in “{name}”.'**
  String filesNothingNew(String name);

  /// No description provided for @filesRename.
  ///
  /// In en, this message translates to:
  /// **'Rename'**
  String get filesRename;

  /// No description provided for @filesRenameWhat.
  ///
  /// In en, this message translates to:
  /// **'Only the name in the app changes, not the folder.'**
  String get filesRenameWhat;

  /// No description provided for @filesName.
  ///
  /// In en, this message translates to:
  /// **'Name'**
  String get filesName;

  /// No description provided for @filesRemove.
  ///
  /// In en, this message translates to:
  /// **'Remove'**
  String get filesRemove;

  /// No description provided for @filesRemoveAsk.
  ///
  /// In en, this message translates to:
  /// **'Remove “{name}”?'**
  String filesRemoveAsk(String name);

  /// No description provided for @filesRemoveWhat.
  ///
  /// In en, this message translates to:
  /// **'The app forgets what it read there. The files themselves stay untouched.'**
  String get filesRemoveWhat;

  /// No description provided for @filesLeftOut.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 file was not read. See why.} other{{count} files were not read. See why.}}'**
  String filesLeftOut(int count);

  /// No description provided for @filesUnread.
  ///
  /// In en, this message translates to:
  /// **'What is not read, and why'**
  String get filesUnread;

  /// No description provided for @filesUnreadNone.
  ///
  /// In en, this message translates to:
  /// **'Everything is read.'**
  String get filesUnreadNone;

  /// No description provided for @filesUnreadMore.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{and 1 more} other{and {count} more}}'**
  String filesUnreadMore(int count);

  /// No description provided for @filesMeaning.
  ///
  /// In en, this message translates to:
  /// **'Also find other words with the same meaning'**
  String get filesMeaning;

  /// No description provided for @filesMeaningWhat.
  ///
  /// In en, this message translates to:
  /// **'Often finds the right place even when you ask in other words than the file uses. It runs on this computer. The app prepares your files once before that, and with many files that takes hours.'**
  String get filesMeaningWhat;

  /// No description provided for @filesMeaningNeeds.
  ///
  /// In en, this message translates to:
  /// **'For this the app downloads a model once: {size}. After that it needs no internet, and your files stay on this computer.'**
  String filesMeaningNeeds(String size);

  /// No description provided for @filesMeaningAgain.
  ///
  /// In en, this message translates to:
  /// **'The model for this is not complete on this computer. Download it again: {size}. Until then the app looks for your words.'**
  String filesMeaningAgain(String size);

  /// No description provided for @filesMeaningTime.
  ///
  /// In en, this message translates to:
  /// **'Then the app prepares your files. On a fast computer that takes {time}, on an older one several times as long. Meanwhile you can ask as before.'**
  String filesMeaningTime(String time);

  /// No description provided for @filesMeaningTimeLong.
  ///
  /// In en, this message translates to:
  /// **'Then the app prepares your files. With thousands of documents that takes hours. Meanwhile you can ask as before.'**
  String get filesMeaningTimeLong;

  /// No description provided for @filesTakesLittle.
  ///
  /// In en, this message translates to:
  /// **'a few minutes'**
  String get filesTakesLittle;

  /// No description provided for @filesTakesMinutes.
  ///
  /// In en, this message translates to:
  /// **'about {count} minutes'**
  String filesTakesMinutes(int count);

  /// No description provided for @filesTakesHours.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{about 1 hour} other{about {count} hours}}'**
  String filesTakesHours(int count);

  /// No description provided for @filesTakesDays.
  ///
  /// In en, this message translates to:
  /// **'about {count} days'**
  String filesTakesDays(int count);

  /// No description provided for @filesMeaningFrom.
  ///
  /// In en, this message translates to:
  /// **'The model comes from Google under the Apache 2.0 licence. Google also requires that you follow its rules of use.'**
  String get filesMeaningFrom;

  /// No description provided for @filesMeaningLicence.
  ///
  /// In en, this message translates to:
  /// **'Licence'**
  String get filesMeaningLicence;

  /// No description provided for @filesMeaningRules.
  ///
  /// In en, this message translates to:
  /// **'Rules of use'**
  String get filesMeaningRules;

  /// No description provided for @filesMeaningRoom.
  ///
  /// In en, this message translates to:
  /// **'The download needs {needed}, and only {free} are free. Free some space first.'**
  String filesMeaningRoom(String needed, String free);

  /// No description provided for @filesMeaningComing.
  ///
  /// In en, this message translates to:
  /// **'You can go on asking and change the page. Only leave the app open, or the download starts from the beginning.'**
  String get filesMeaningComing;

  /// No description provided for @filesMeaningKept.
  ///
  /// In en, this message translates to:
  /// **'The downloaded model is still on this computer and takes {size}.'**
  String filesMeaningKept(String size);

  /// No description provided for @filesMeaningErase.
  ///
  /// In en, this message translates to:
  /// **'Delete the model'**
  String get filesMeaningErase;

  /// No description provided for @filesMeaningInUse.
  ///
  /// In en, this message translates to:
  /// **'The model is still in use and could not be deleted. Close the app, open it again and try once more.'**
  String get filesMeaningInUse;

  /// No description provided for @filesMeaningMaking.
  ///
  /// In en, this message translates to:
  /// **'Your files are being prepared. The card above says how far that is. You can go on asking as before.'**
  String get filesMeaningMaking;

  /// No description provided for @filesMeaningAfterReading.
  ///
  /// In en, this message translates to:
  /// **'Preparing begins as soon as your files are read.'**
  String get filesMeaningAfterReading;

  /// No description provided for @filesMeaningHeld.
  ///
  /// In en, this message translates to:
  /// **'Preparing has stopped. {done} of {total} pieces of text are done.'**
  String filesMeaningHeld(int done, int total);

  /// No description provided for @filesMeaningReady.
  ///
  /// In en, this message translates to:
  /// **'Everything is prepared. Questions now also find other words with the same meaning.'**
  String get filesMeaningReady;

  /// No description provided for @filesMeaningOllama.
  ///
  /// In en, this message translates to:
  /// **'At the moment Ollama helps with this. The app can do it alone, too: turn this off and on again. It then downloads its own model and prepares your files anew. There is no way back to Ollama after that.'**
  String get filesMeaningOllama;

  /// No description provided for @filesMeaningBroken.
  ///
  /// In en, this message translates to:
  /// **'The model that finds other words with the same meaning does not run. Try again, or download it again. Until then the app looks for your words.'**
  String get filesMeaningBroken;

  /// No description provided for @filesMeaningRenew.
  ///
  /// In en, this message translates to:
  /// **'Download again'**
  String get filesMeaningRenew;

  /// No description provided for @filesScans.
  ///
  /// In en, this message translates to:
  /// **'Also read scanned pages'**
  String get filesScans;

  /// No description provided for @filesScansWhat.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =0{Scanned pages are only pictures.} =1{1 page in your folders is only a picture.} other{{count} pages in your folders are only pictures.}} A model can read the text on them. It runs on this computer.'**
  String filesScansWhat(int count);

  /// No description provided for @filesScansAgain.
  ///
  /// In en, this message translates to:
  /// **'The model for this is not complete on this computer. Download it again: {size}.'**
  String filesScansAgain(String size);

  /// No description provided for @filesScansTime.
  ///
  /// In en, this message translates to:
  /// **'Then the app reads the scanned pages. On a fast computer that takes {time}, on an older one several times as long. Meanwhile you can ask as before.'**
  String filesScansTime(String time);

  /// No description provided for @filesScansTimeLong.
  ///
  /// In en, this message translates to:
  /// **'Then the app reads the scanned pages. With thousands of them that takes hours. Meanwhile you can ask as before.'**
  String get filesScansTimeLong;

  /// No description provided for @filesScansFrom.
  ///
  /// In en, this message translates to:
  /// **'The model comes from Baidu under the Apache 2.0 licence.'**
  String get filesScansFrom;

  /// No description provided for @filesScansReading.
  ///
  /// In en, this message translates to:
  /// **'The scanned pages are being read. The card above says how far that is. You can go on asking as before.'**
  String get filesScansReading;

  /// No description provided for @filesScansAfterReading.
  ///
  /// In en, this message translates to:
  /// **'The scanned pages come as soon as your other files are read.'**
  String get filesScansAfterReading;

  /// No description provided for @filesScansHeld.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 scanned page is still waiting.} other{{count} scanned pages are still waiting.}}'**
  String filesScansHeld(int count);

  /// No description provided for @filesScansReady.
  ///
  /// In en, this message translates to:
  /// **'All scanned pages are read. The model can misread something: check important details in the file itself.'**
  String get filesScansReady;

  /// No description provided for @filesScansBroken.
  ///
  /// In en, this message translates to:
  /// **'The model that reads scanned pages does not run. Try again, or download it again.'**
  String get filesScansBroken;

  /// No description provided for @filesScansDone.
  ///
  /// In en, this message translates to:
  /// **'Scanned pages read: {done} of {total}'**
  String filesScansDone(int done, int total);

  /// No description provided for @filesScansRests.
  ///
  /// In en, this message translates to:
  /// **'Paused after {done} of {total} scanned pages'**
  String filesScansRests(int done, int total);

  /// No description provided for @filesFailDialog.
  ///
  /// In en, this message translates to:
  /// **'The window for choosing a folder did not open. Type the path instead.'**
  String get filesFailDialog;

  /// No description provided for @filesFailUnsupported.
  ///
  /// In en, this message translates to:
  /// **'This device cannot search files. Use the app on a computer with Windows or Linux.'**
  String get filesFailUnsupported;

  /// No description provided for @filesFailInternal.
  ///
  /// In en, this message translates to:
  /// **'Something went wrong in the app. Close it and open it again.'**
  String get filesFailInternal;

  /// No description provided for @filesFailBusy.
  ///
  /// In en, this message translates to:
  /// **'The app is still busy with your files. Wait a moment and try again.'**
  String get filesFailBusy;

  /// No description provided for @filesFailOtherProgram.
  ///
  /// In en, this message translates to:
  /// **'The app is open a second time and reads there. Close the other window and try again.'**
  String get filesFailOtherProgram;

  /// No description provided for @filesFailUnusable.
  ///
  /// In en, this message translates to:
  /// **'What the app has read cannot be opened. It may come from a newer version, so install the latest one.'**
  String get filesFailUnusable;

  /// No description provided for @filesFailInside.
  ///
  /// In en, this message translates to:
  /// **'The app keeps its own data in this folder. Choose another one, or a folder inside it.'**
  String get filesFailInside;

  /// No description provided for @filesFailNetwork.
  ///
  /// In en, this message translates to:
  /// **'The app\'s own data lies on a network drive, and the search needs it on this computer. Install the app for an account whose folders are here.'**
  String get filesFailNetwork;

  /// No description provided for @filesFailFolder.
  ///
  /// In en, this message translates to:
  /// **'The app cannot find this folder. Check the path, and whether the drive is plugged in or the other computer is on.'**
  String get filesFailFolder;

  /// No description provided for @filesFailOverlap.
  ///
  /// In en, this message translates to:
  /// **'“{name}” is one of your folders already. This one is the same, lies in it or holds it. Choose another folder, or remove “{name}” first.'**
  String filesFailOverlap(String name);

  /// No description provided for @filesFailName.
  ///
  /// In en, this message translates to:
  /// **'Another folder already has this name. Choose a different one.'**
  String get filesFailName;

  /// No description provided for @filesFailNoSource.
  ///
  /// In en, this message translates to:
  /// **'This folder is not among yours any more. Add it again.'**
  String get filesFailNoSource;

  /// No description provided for @filesFailNoFile.
  ///
  /// In en, this message translates to:
  /// **'This file has changed since the answer. Ask again.'**
  String get filesFailNoFile;

  /// No description provided for @filesFailChanged.
  ///
  /// In en, this message translates to:
  /// **'The folder changed while the app counted. Count again.'**
  String get filesFailChanged;

  /// No description provided for @filesFailFull.
  ///
  /// In en, this message translates to:
  /// **'This computer has no room left. Free some space, then try again.'**
  String get filesFailFull;

  /// No description provided for @filesFailStorage.
  ///
  /// In en, this message translates to:
  /// **'The app could not save what it read. Check whether its drive works, then try again.'**
  String get filesFailStorage;

  /// No description provided for @filesFailNoMeaning.
  ///
  /// In en, this message translates to:
  /// **'The search for the same meaning is off. Turn on “Also find other words with the same meaning”.'**
  String get filesFailNoMeaning;

  /// No description provided for @filesFailMeaningChanged.
  ///
  /// In en, this message translates to:
  /// **'The model for the same meaning is another one now. Turn its switch off and on again.'**
  String get filesFailMeaningChanged;

  /// No description provided for @filesFailMeaning.
  ///
  /// In en, this message translates to:
  /// **'The model for the same meaning does not answer. Start its program and go on; until then the app looks for your words.'**
  String get filesFailMeaning;

  /// No description provided for @filesFailNotUnderstood.
  ///
  /// In en, this message translates to:
  /// **'The search for the same meaning is not ready yet. Ask again later.'**
  String get filesFailNotUnderstood;

  /// No description provided for @filesFailTooLong.
  ///
  /// In en, this message translates to:
  /// **'This question is too long for the model. Ask a shorter one.'**
  String get filesFailTooLong;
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
      <String>['de', 'en', 'fr'].contains(locale.languageCode);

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
    case 'fr':
      return AppLocalizationsFr();
  }

  throw FlutterError(
    'AppLocalizations.delegate failed to load unsupported locale "$locale". This is likely '
    'an issue with the localizations generation tool. Please file an issue '
    'on GitHub with a reproducible sample app and the gen-l10n configuration '
    'that was used.',
  );
}
