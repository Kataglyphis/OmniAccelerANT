/// The developer demos (the greet call, the SQLite check and the GStreamer controls) show only when the app is built with
/// `--dart-define=OMNI_DEVELOPER_DEMOS=true`, so a default start shows none of them. Tests turn it on to run the demos.
// The define read as a constant: dart2wasm has no runtime bool.fromEnvironment, and About me threw on the web.
bool developerDemos = const bool.fromEnvironment('OMNI_DEVELOPER_DEMOS');
