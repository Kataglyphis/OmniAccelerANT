import 'dart:ffi' show Abi;
import 'dart:io' show Platform;

/// Such as `linux_x64, Linux 6.17.0-8-generic`; neither names the computer or the person.
String get systemName => '${Abi.current()}, ${Platform.operatingSystemVersion}';
