import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

Never finishSelfCheck(String message, int code) {
  (code == 0 ? stdout : stderr).writeln(message);
  exit(code);
}

/// The bytes of a file named on the command line.
Future<Uint8List> readSelfCheckFile(String path) => File(path).readAsBytes();

/// Writes a self-check's result as JSON: a GUI-subsystem Windows app has no stdout a caller can read.
void writeSelfCheckReport(String path, Map<String, Object?> report) =>
    File(path).writeAsStringSync('${jsonEncode(report)}\n');
