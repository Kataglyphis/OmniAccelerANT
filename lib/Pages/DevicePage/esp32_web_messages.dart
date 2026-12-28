/// TP-W8.5: what crosses between the Devices page and `web/esp32/esp32-serial.mjs`, as JSON, without `dart:js_interop`.
library;

import 'package:omni_accelerant/src/rust/api/esp32.dart';

/// A port as the module lists it: the fields of OxidANT's `Esp32Device`.
Esp32Device esp32DeviceFromJson(Map<String, dynamic> json) => Esp32Device(
  path: json['path'] as String,
  serialNumber: json['serialNumber'] as String?,
  product: json['product'] as String?,
  manufacturer: json['manufacturer'] as String?,
  vendorId: json['vendorId'] as int,
  productId: json['productId'] as int,
  espressif: json['espressif'] as bool,
);

/// An event as the module sends it: the fields of OxidANT's `Esp32Event`.
Esp32Event esp32EventFromJson(Map<String, dynamic> json) => Esp32Event(
  kind: json['kind'] as String,
  text: json['text'] as String?,
  value: json['value'] as int?,
  flag: json['flag'] as bool?,
  scorePermille: json['scorePermille'] as int?,
  firmware: json['firmware'] as String?,
  protocol: json['protocol'] as int?,
  mac: json['mac'] as String?,
  uptimeMs: json['uptimeMs'] as int?,
  freeHeap: json['freeHeap'] as int?,
  temperatureCentiC: json['temperatureCentiC'] as int?,
  detectionCount: json['detectionCount'] as int?,
);

/// The host messages, as the serde JSON of OxidANT's `Message` that the wasm encoder reads.
Map<String, Object> esp32SetLedMessage({
  required int red,
  required int green,
  required int blue,
  required int blinkMs,
}) => <String, Object>{
  'SetLed': <String, int>{
    'red': red,
    'green': green,
    'blue': blue,
    'blink_ms': blinkMs,
  },
};

Map<String, Object> esp32PingMessage(int id) => <String, Object>{
  'Ping': <String, int>{'id': id},
};

Map<String, Object> esp32TelemetryPeriodMessage(int ms) => <String, Object>{
  'SetTelemetryPeriod': <String, int>{'ms': ms},
};
