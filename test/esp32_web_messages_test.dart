// TP-W8.5: the JSON web/esp32/esp32-serial.mjs exchanges with the Devices page, read and written without a browser.

import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:omni_accelerant/Pages/DevicePage/esp32_web_messages.dart';
import 'package:omni_accelerant/src/rust/api/esp32.dart';

void main() {
  test(
    "a hello as the module sends it reads as the desktop bridge's event",
    () {
      // As eventOf() writes it: every field of OxidANT's Esp32Event, the unset ones null.
      const String json =
          '{"kind":"hello","text":"ESP32-S3","value":null,"flag":null,"scorePermille":null,'
          '"firmware":"0.3.12","protocol":1,"mac":"E8:06:90:9D:3E:78","uptimeMs":1500,'
          '"freeHeap":null,"temperatureCentiC":null,"detectionCount":null}';
      final Esp32Event event = esp32EventFromJson(
        jsonDecode(json) as Map<String, dynamic>,
      );
      expect(event.kind, 'hello');
      expect(event.text, 'ESP32-S3');
      expect(event.firmware, '0.3.12');
      expect(event.mac, 'E8:06:90:9D:3E:78');
      expect(event.uptimeMs, 1500);
      expect(event.freeHeap, isNull);
    },
  );

  test('a negative temperature and the button flag survive', () {
    final Esp32Event event = esp32EventFromJson(<String, dynamic>{
      'kind': 'telemetry',
      'flag': true,
      'temperatureCentiC': -250,
      'detectionCount': 3,
    });
    expect(event.flag, isTrue);
    expect(event.temperatureCentiC, -250);
    expect(event.detectionCount, 3);
  });

  test('a granted port reads as a device, Espressif marked', () {
    final Esp32Device device = esp32DeviceFromJson(
      jsonDecode(
        '{"path":"serial:0","serialNumber":null,"product":null,"manufacturer":"Espressif",'
        '"vendorId":12346,"productId":4097,"espressif":true}',
      ) as Map<String, dynamic>,
    );
    expect(device.path, 'serial:0');
    expect(device.vendorId, 0x303a);
    expect(device.espressif, isTrue);
  });

  test("the host messages are OxidANT's serde JSON", () {
    expect(
      jsonEncode(esp32SetLedMessage(red: 1, green: 2, blue: 3, blinkMs: 400)),
      '{"SetLed":{"red":1,"green":2,"blue":3,"blink_ms":400}}',
    );
    expect(jsonEncode(esp32PingMessage(42)), '{"Ping":{"id":42}}');
    expect(
      jsonEncode(esp32TelemetryPeriodMessage(250)),
      '{"SetTelemetryPeriod":{"ms":250}}',
    );
  });
}
