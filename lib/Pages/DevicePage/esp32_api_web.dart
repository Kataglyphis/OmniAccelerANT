/// TP-W8.5: the web build's ESP32, through `web/esp32/esp32-serial.mjs` and the browser's Web Serial.
library;

import 'dart:async';
import 'dart:convert';
import 'dart:js_interop';
import 'dart:js_interop_unsafe';

import 'package:web/web.dart' as web;

import 'package:omni_accelerant/Pages/DevicePage/esp32_controller.dart';
import 'package:omni_accelerant/Pages/DevicePage/esp32_web_messages.dart';
import 'package:omni_accelerant/src/retried_load.dart';
import 'package:omni_accelerant/src/rust/api/esp32.dart';

extension type _Esp32Module._(JSObject _) implements JSObject {
  external JSPromise<JSString> ports();
  external JSPromise<JSBoolean> requestPort();
  external void watchPorts(JSFunction onChange);
  external JSPromise<JSAny?> connect(JSString path, JSFunction onEvent);
  external void send(JSString messageJson);
  external JSPromise<JSAny?> disconnect();
}

/// The module's failure, its message without a Dart prefix, as the desktop bridge's errors read.
class WebSerialException implements Exception {
  const WebSerialException(this.message);

  final String message;

  @override
  String toString() => message;
}

/// The web build's bridge.
Esp32Api defaultEsp32Api() => WebSerialEsp32Api();

class WebSerialEsp32Api implements Esp32Api {
  late final RetriedLoad<_Esp32Module> _load = RetriedLoad<_Esp32Module>(
    _import,
  );

  /// The module once loaded: the commands are synchronous, as the desktop bridge's are.
  _Esp32Module? _loaded;
  StreamController<Esp32Event>? _events;
  final StreamController<void> _portChanges =
      StreamController<void>.broadcast();
  int _nextPing = 1;

  /// Chromium never asks an address again whose import failed, so each retry has one of its own.
  Future<_Esp32Module> _import(int attempt) async {
    final Uri address = Uri.parse(
      web.document.baseURI,
    ).resolve('esp32/esp32-serial.mjs${attempt > 0 ? '?retry=$attempt' : ''}');
    final _Esp32Module module =
        await importModule('$address'.toJS).toDart as _Esp32Module;
    module.watchPorts((() => _portChanges.add(null)).toJS);
    return _loaded = module;
  }

  @override
  Stream<void> get portChanges => _portChanges.stream;

  @override
  bool get available =>
      web.window.isSecureContext && web.window.navigator.has('serial');

  @override
  bool get canRequestPort => available;

  @override
  Future<bool> requestPort() async {
    final _Esp32Module module = await _load();
    return (await _call(module.requestPort())).toDart;
  }

  @override
  Future<List<Esp32Device>> listDevices() async {
    final _Esp32Module module = await _load();
    final String json = (await _call(module.ports())).toDart;
    return <Esp32Device>[
      for (final Object? device in jsonDecode(json) as List<Object?>)
        esp32DeviceFromJson(device! as Map<String, dynamic>),
    ];
  }

  @override
  Stream<Esp32Event> connect(String path) {
    final StreamController<Esp32Event> events = StreamController<Esp32Event>();
    _events = events;
    events.onListen = () async {
      try {
        final _Esp32Module module = await _load();
        void onEvent(JSString json) {
          if (events.isClosed) return;
          events.add(
            esp32EventFromJson(jsonDecode(json.toDart) as Map<String, dynamic>),
          );
        }

        await _call(module.connect(path.toJS, onEvent.toJS));
      } on Object catch (error) {
        // As on the desktop: an open that fails arrives through the stream.
        events.addError(error);
        await events.close();
      }
    };
    return events.stream;
  }

  @override
  Future<void> disconnect() async {
    final StreamController<Esp32Event>? events = _events;
    _events = null;
    if (!_load.started) return;
    await _call((await _load()).disconnect());
    await events?.close();
  }

  void _send(Map<String, Object> message) {
    final _Esp32Module? module = _loaded;
    if (module == null) throw const WebSerialException('no ESP32 link is open');
    try {
      module.send(jsonEncode(message).toJS);
    } on Object catch (error) {
      throw WebSerialException(_message(error));
    }
  }

  @override
  void setLed({
    required int red,
    required int green,
    required int blue,
    required int blinkMs,
  }) => _send(
    esp32SetLedMessage(red: red, green: green, blue: blue, blinkMs: blinkMs),
  );

  @override
  void ping() => _send(esp32PingMessage(_nextPing++));

  @override
  void setTelemetryPeriod(int ms) => _send(esp32TelemetryPeriodMessage(ms));
}

/// A JS promise's value, its rejection as a [WebSerialException] with the JS message.
Future<T> _call<T extends JSAny?>(JSPromise<T> promise) async {
  try {
    return await promise.toDart;
  } on Object catch (error) {
    throw WebSerialException(_message(error));
  }
}

/// The JS error's text without the `Error: ` its toString adds.
String _message(Object error) =>
    '$error'.replaceFirst(RegExp(r'^[A-Za-z]*Error: '), '');
