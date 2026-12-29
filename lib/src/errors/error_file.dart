import 'dart:ui' show ErrorCallback;

import 'package:flutter/foundation.dart';
import 'package:omni_accelerant/src/errors/error_file_stub.dart'
    if (dart.library.io) 'package:omni_accelerant/src/errors/error_file_io.dart'
    as platform;
// Apart from the file: a test of the file must compile for Chrome, which has no dart:ffi.
import 'package:omni_accelerant/src/errors/system_name_stub.dart'
    if (dart.library.io) 'package:omni_accelerant/src/errors/system_name_io.dart';
import 'package:omni_accelerant/src/updates/update_check.dart' show appVersion;

/// The uncaught errors noted on this device, for the person to read, copy and delete.
abstract interface class ErrorFile {
  /// Notes [error] once until [delete]: one that comes back with every frame would push the others out.
  void add(Object error, StackTrace? stack);

  /// The notes, oldest first; empty without any.
  String read();

  void delete();
}

/// The file [noteErrors] writes to; null on the web, which keeps nothing.
ErrorFile? get errorFile => _errorFile;
ErrorFile? _errorFile;

/// The file in the app's support directory; null on the web and where that directory is missing.
Future<ErrorFile?> openErrorFile() => platform.openErrorFile();

/// From here on every uncaught error of Flutter, Dart and the platform goes to [file] too, not only to the console.
void noteErrors(ErrorFile file) {
  _errorFile = file;
  final FlutterExceptionHandler? shown = FlutterError.onError;
  FlutterError.onError = (FlutterErrorDetails details) {
    if (!details.silent) file.add(details.exception, details.stack);
    shown?.call(details);
  };
  final ErrorCallback? handled = PlatformDispatcher.instance.onError;
  PlatformDispatcher.instance.onError = (Object error, StackTrace stack) {
    file.add(error, stack);
    // Not handled, so the engine still prints it.
    return handled?.call(error, stack) ?? false;
  };
}

/// [error] as text: when, which version, on what, its type and [codePlaces]. Its own words can quote a question, a file
/// name or a key, so they stand there only as [words], which a caller must have checked.
String errorNote(Object error, StackTrace? stack, {String? words}) => <String>[
  '${DateTime.now().toUtc().toIso8601String()} · OmniAccelerANT $appVersion · $systemName',
  words == null ? '${error.runtimeType}' : '${error.runtimeType}: $words',
  ...codePlaces(stack),
].join('\n');

/// `#0      Chat.send (package:omni_accelerant/chat.dart:12:3)`: a function and its library, never a value or a folder.
final RegExp _place = RegExp(
  r'^#\d+ +(?:new )?\S+ \((?:package|dart):[^\s()]+\)$',
);

/// The lines of [stack] that name a place in the code; any other line could hold anything.
List<String> codePlaces(StackTrace? stack) => '${stack ?? ''}'
    .split('\n')
    .map((line) => line.trimRight().replaceAll('<anonymous closure>', '<fn>'))
    .where(_place.hasMatch)
    .take(30)
    .toList();
