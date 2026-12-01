import 'agent_test.dart' as agent;
import 'image_detection_test.dart' as image;
import 'simple_test.dart' as simple;
import 'text_generate_test.dart' as text;
import 'webcam_frame_test.dart' as frame;

/// Windows builds one integration app per target; this one runs the app start, the frame, Images, text and agent tests.
void main() {
  simple.main();
  frame.main();
  image.main();
  text.main();
  agent.main();
}
