/// The browser keeps no index: the mode is not offered there.
Future<String> knowledgeDir() => Future<String>.error(
  UnsupportedError('an index of files lives on the desktop only'),
);

Future<String> meaningModelDir() => knowledgeDir();

Future<String> scanModelDir() => knowledgeDir();

bool folderExists(String path) => false;

Future<bool> isThere(String path) async => false;

int? freeBytes(String path) => null;

Future<List<String>> ollamaModels(String server) async => const <String>[];
