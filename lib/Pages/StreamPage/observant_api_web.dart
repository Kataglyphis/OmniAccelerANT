import 'dart:async';
import 'dart:convert';
import 'dart:js_interop';

import 'package:flutter/widgets.dart';
import 'package:web/web.dart' as web;

import 'package:omni_accelerant/Pages/StreamPage/observant_api.dart';
import 'package:omni_accelerant/Pages/StreamPage/remote/remote_observant.dart';
import 'package:omni_accelerant/Pages/StreamPage/remote/remote_observant_panel.dart';
import 'package:omni_accelerant/Pages/StreamPage/remote/remote_platform_web.dart';
import 'package:omni_accelerant/utils/fetch_body_web.dart';

/// How long a request may take: one on a socket that died unnoticed would otherwise wait for minutes.
const int _timeoutMs = 8000;

/// This browser's explicit ObservANT address; every request below resolves against it, or the page without one.
final RemoteObservantController remoteObservant = RemoteObservantController(
  const WebRemoteObservantPlatform(),
);

/// [path] on the explicit ObservANT, or on the page's own origin; pictures and clip links take it too.
String observantUrl(String path) => remoteObservant.resolve(path);

/// The live camera page's address field and connection status.
Widget? remoteObservantPanel() =>
    RemoteObservantPanel(controller: remoteObservant);

/// The public site's line for a visitor with an ObservANT at home; [camera] shows once it answers.
Widget? remoteObservantTile(List<Widget> camera) =>
    RemoteObservantTile(controller: remoteObservant, camera: camera);

/// The body of a GET to [path] on ObservANT; `null` when nothing answers it.
Future<String?> _get(String path, {int timeoutMs = _timeoutMs}) async {
  try {
    final response = await web.window
        .fetch(
          observantUrl(path).toJS,
          web.RequestInit(signal: web.AbortSignal.timeout(timeoutMs)),
        )
        .toDart;
    if (!response.ok) {
      return null;
    }
    return (await response.text().toDart).toDart;
  } on Object {
    return null;
  }
}

/// The web build's side: ObservANT is the explicit address, or the origin that served the page.
ObservantApi createObservantApi() => const _WebObservant();

class _WebObservant implements ObservantApi {
  const _WebObservant();

  @override
  Future<String?> fetchFrom(String url) => _get(url);

  @override
  Future<String?> fetchHealthz() => _get('/healthz');

  @override
  Future<String?> fetchVisits() => _get('/visits');

  @override
  Future<String?> fetchObservantSettings() => _get('/settings');

  // Its first answer starts each GPU driver.
  @override
  Future<String?> fetchDevices() => _get('/devices', timeoutMs: 60000);

  @override
  Future<bool> saveObservantSettings(Map<String, Object> update) =>
      _save(update);

  @override
  Future<ObservantReply?> postToObservant(
    String path,
    Map<String, Object> body, {
    Future<void>? cancel,
  }) => _post(path, body, cancel: cancel);

  @override
  Future<ObservantStream?> streamFromObservant(
    String path,
    Map<String, Object> body, {
    Future<void>? cancel,
  }) => _stream(path, body, cancel: cancel);
}

/// Longer than ObservANT's own 300 s, so its answer to a slow model arrives before this gives up.
const Duration _modelTimeout = Duration(seconds: 310);

Future<ObservantReply?> _post(
  String path,
  Map<String, Object> body, {
  Future<void>? cancel,
}) async {
  final abort = web.AbortController();
  final timer = Timer(_modelTimeout, () => abort.abort());
  unawaited(cancel?.then((_) => abort.abort()));
  try {
    final response = await web.window
        .fetch(
          observantUrl(path).toJS,
          web.RequestInit(
            signal: abort.signal,
            method: 'POST',
            headers:
                <String, String>{'content-type': 'application/json'}.jsify()
                    as web.HeadersInit,
            body: jsonEncode(body).toJS,
          ),
        )
        .toDart;
    return (
      status: response.status,
      body: (await response.text().toDart).toDart,
    );
  } on Object {
    return null;
  } finally {
    timer.cancel();
  }
}

Future<ObservantStream?> _stream(
  String path,
  Map<String, Object> body, {
  Future<void>? cancel,
}) async {
  final abort = web.AbortController();
  final timer = Timer(_modelTimeout, () => abort.abort());
  unawaited(cancel?.then((_) => abort.abort()));
  try {
    final response = await web.window
        .fetch(
          observantUrl(path).toJS,
          web.RequestInit(
            signal: abort.signal,
            method: 'POST',
            headers:
                <String, String>{
                      'content-type': 'application/json',
                      'accept': 'application/x-ndjson',
                    }.jsify()
                    as web.HeadersInit,
            body: jsonEncode(body).toJS,
          ),
        )
        .toDart;
    final type = response.headers.get('content-type') ?? '';
    return (
      status: response.status,
      lines: type.startsWith('application/x-ndjson'),
      body: fetchBodyChunks(response.body).transform(
        StreamTransformer<List<int>, List<int>>.fromHandlers(
          handleDone: (sink) {
            timer.cancel();
            sink.close();
          },
        ),
      ),
    );
  } on Object {
    timer.cancel();
    return null;
  }
}

Future<bool> _save(Map<String, Object> update) async {
  try {
    final response = await web.window
        .fetch(
          observantUrl('/settings').toJS,
          web.RequestInit(
            signal: web.AbortSignal.timeout(_timeoutMs),
            method: 'POST',
            headers:
                <String, String>{'content-type': 'application/json'}.jsify()
                    as web.HeadersInit,
            body: jsonEncode(update).toJS,
          ),
        )
        .toDart;
    return response.ok;
  } on Object {
    return false;
  }
}
