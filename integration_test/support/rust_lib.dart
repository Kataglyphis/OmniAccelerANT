import 'package:omni_accelerant/src/rust/frb_generated.dart';

Future<void>? _init;

/// One `RustLib.init` per app, so several test files can share one integration build.
Future<void> initRustLibOnce() => _init ??= RustLib.init();
