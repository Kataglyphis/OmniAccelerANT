import 'package:anthology/Pages/Footer/footer.dart';
import 'package:anthology/app_attributes.dart';
import 'package:material_ui/material_ui.dart';

import 'package:omni_accelerant/Pages/AiPlaygroundPage/ai_page_frame.dart';
import 'package:omni_accelerant/Pages/StreamPage/browser_camera_section.dart';
import 'package:omni_accelerant/Pages/StreamPage/camera_header.dart';
import 'package:omni_accelerant/Pages/StreamPage/observant_api_stub.dart'
    if (dart.library.js_interop) 'package:omni_accelerant/Pages/StreamPage/observant_api_web.dart';
import 'package:omni_accelerant/Pages/StreamPage/observant_panels.dart';

/// The live camera page of the public site: detection on the visitor's own camera, and below it a line for whoever has an
/// ObservANT at home. It asks for no stream, as nothing there could answer.
class HostedStreamPage extends StatelessWidget {
  const HostedStreamPage({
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
      CameraPageHeader(mode: CameraMode.live, appAttributes: appAttributes),
      const BrowserCameraSection(titled: false),
      ?remoteObservantTile(observantPanels(own: false)),
    ],
  );
}
