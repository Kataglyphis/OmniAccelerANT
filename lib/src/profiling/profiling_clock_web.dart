import 'package:web/web.dart' as web;

/// Microseconds on the clock that stamps FrameTiming in a browser, where Timeline.now counts milliseconds.
int profilingNow() => (web.window.performance.now() * 1000).toInt();
