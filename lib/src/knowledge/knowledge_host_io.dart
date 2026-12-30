import 'dart:async';
import 'dart:convert';
import 'dart:ffi';
import 'dart:io';

import 'package:ffi/ffi.dart';
import 'package:path_provider/path_provider.dart';

/// The app's own folder for the index. On Windows the support folder travels with the account, which gigabytes must not.
Future<String> knowledgeDir() async {
  final Directory own = Platform.isWindows
      ? await getApplicationCacheDirectory()
      : await getApplicationSupportDirectory();
  return '${own.path}${Platform.pathSeparator}knowledge';
}

bool folderExists(String path) => Directory(path).existsSync();

/// What an ordinary user may still write on the disk of the folder [path]; null when the system does not say.
int? freeBytes(String path) => using(
  (Arena arena) => Platform.isWindows
      ? _freeOnWindows(path.toNativeUtf16(allocator: arena), arena)
      : _freeOnLinux(path.toNativeUtf8(allocator: arena), arena),
);

int? _freeOnLinux(Pointer<Utf8> path, Arena arena) {
  // glibc's struct statvfs begins with f_bsize, f_frsize, f_blocks, f_bfree and f_bavail; all of it takes 112 bytes.
  final Pointer<UnsignedLong> stat = arena<UnsignedLong>(32);
  final int failed = DynamicLibrary.process()
      .lookupFunction<
        Int Function(Pointer<Utf8>, Pointer<UnsignedLong>),
        int Function(Pointer<Utf8>, Pointer<UnsignedLong>)
      >('statvfs')(path, stat);
  return failed == 0 ? stat[1] * stat[4] : null;
}

int? _freeOnWindows(Pointer<Utf16> path, Arena arena) {
  final Pointer<Uint64> free = arena<Uint64>();
  final int worked = DynamicLibrary.open('kernel32.dll')
      .lookupFunction<
        Int32 Function(
          Pointer<Utf16>,
          Pointer<Uint64>,
          Pointer<Uint64>,
          Pointer<Uint64>,
        ),
        int Function(
          Pointer<Utf16>,
          Pointer<Uint64>,
          Pointer<Uint64>,
          Pointer<Uint64>,
        )
      >('GetDiskFreeSpaceExW')(path, free, nullptr, nullptr);
  return worked == 0 ? null : free.value;
}

/// The names of the models that the Ollama at [server] holds itself; none when nothing answers there.
Future<List<String>> ollamaModels(String server) async {
  final HttpClient client = HttpClient()
    ..connectionTimeout = const Duration(seconds: 1)
    // A proxy would hand the question to another computer.
    ..findProxy = (Uri _) => 'DIRECT';
  try {
    return await _models(
      client,
      Uri.parse('$server/api/tags'),
    ).timeout(const Duration(seconds: 3));
  } on Object {
    // Most computers have no Ollama, and then there is nothing to offer.
    return const <String>[];
  } finally {
    client.close(force: true);
  }
}

Future<List<String>> _models(HttpClient client, Uri tags) async {
  final HttpClientResponse reply = await (await client.getUrl(tags)).close();
  final Object? json = jsonDecode(await utf8.decodeStream(reply));
  if (json is! Map<String, Object?>) return const <String>[];
  return <String>[
    if (json['models'] case final List<Object?> models)
      for (final Object? model in models)
        // One with a remote host only passes texts on to a cloud.
        if (model case {'name': final String name}
            when !model.containsKey('remote_host'))
          name,
  ];
}
