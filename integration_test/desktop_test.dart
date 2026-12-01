import 'simple_test.dart' as simple;
import 'text_generate_test.dart' as text;
import 'webcam_frame_test.dart' as frame;

/// Windows builds one integration app per target; this one runs the app start, the frame test and the text test.
void main() {
  simple.main();
  frame.main();
  text.main();
}
