import 'package:anthology/Widgets/page_stage.dart';
import 'package:material_ui/material_ui.dart';

/// A page that scrolls [child] and gives its main card the room that `AiPageFrame` does, without the frame's footer.
Widget scrolledPage(Widget child) => LayoutBuilder(
  builder: (BuildContext context, BoxConstraints view) => SingleChildScrollView(
    child: StageRoom(end: view.maxHeight, child: child),
  ),
);
