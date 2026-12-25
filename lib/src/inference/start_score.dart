import 'package:omni_accelerant/src/rust/api/webcam.dart';
import 'package:omni_accelerant/src/rust/frb_generated.dart' show RustLib;

/// OxidANT's default as `omni_web_app_build` writes it into the web app, since a browser may run without the Rust core.
const String _built = String.fromEnvironment('OMNI_START_SCORE');

/// The score a box needs until someone chooses another, on every camera and picture: OxidANT's default.
double startScore([String built = _built]) =>
    double.tryParse(built) ??
    // A web app built by hand may open without the core; its pages must not fail over that.
    (RustLib.instance.initialized ? defaultScoreThreshold() : 0);
