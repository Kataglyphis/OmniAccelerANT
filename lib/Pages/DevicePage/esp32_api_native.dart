/// The desktop and Android builds' ESP32: the Rust bridge, which refuses on Android.
library;

import 'package:omni_accelerant/Pages/DevicePage/esp32_controller.dart';

Esp32Api defaultEsp32Api() => const RustEsp32Api();
