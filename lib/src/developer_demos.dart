/// The developer demos (the greet call, the SQLite check and the GStreamer controls) show only when the app is built with
/// `--dart-define=OMNI_DEVELOPER_DEMOS=true`, so a default start shows none of them.
const bool developerDemos = bool.fromEnvironment('OMNI_DEVELOPER_DEMOS');
