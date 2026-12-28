import 'package:material_ui/material_ui.dart';
import 'package:anthology/Pages/Footer/footer.dart';
import 'package:anthology/app_attributes.dart';
import 'package:omni_accelerant/Pages/AiPlaygroundPage/ai_page_frame.dart';
import 'package:omni_accelerant/Pages/CameraSettingsPage/camera_settings.dart';
import 'package:omni_accelerant/Pages/StreamPage/camera_header.dart';
import 'package:omni_accelerant/Pages/StreamPage/observant_api.dart';
import 'package:omni_accelerant/Pages/StreamPage/observant_api_stub.dart'
    if (dart.library.js_interop) 'package:omni_accelerant/Pages/StreamPage/observant_api_web.dart';

final ObservantApi _observant = createObservantApi();

/// ObservANT's settings, on a page of their own: only an ObservANT camera's own page has them to change.
class CameraSettingsPage extends StatelessWidget {
  const CameraSettingsPage({
    super.key,
    required this.appAttributes,
    required this.footer,
  });

  final AppAttributes appAttributes;
  final Footer footer;

  @override
  Widget build(BuildContext context) => AiPageFrame(
    footer: footer,
    appAttributes: appAttributes,
    children: <Widget>[
      CameraPageHeader(mode: CameraMode.settings, appAttributes: appAttributes),
      CameraSettingsPanel(
        fetchSettings: _observant.fetchObservantSettings,
        saveSettings: _observant.saveObservantSettings,
        fetchHealthz: _observant.fetchHealthz,
        fetchDevices: _observant.fetchDevices,
        preview: (url) => cameraPreview(observantUrl(url)),
        detectionPicture: (url) => recentArrivalPicture(observantUrl(url)),
      ),
    ],
  );
}
