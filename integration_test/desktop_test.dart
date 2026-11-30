import 'simple_test.dart' as simple;
import 'webcam_frame_test.dart' as frame;

/// Windows builds one integration app per target; this one runs the app start and the frame test in it.
void main() {
  simple.main();
  frame.main();
}
