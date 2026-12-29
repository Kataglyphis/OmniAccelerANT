import 'package:flutter_test/flutter_test.dart';
import 'package:omni_accelerant/Pages/AiPlaygroundPage/agent/agent_acts.dart';

/// A target without a camera, a board or ObservANT: its agent only reads.
class NoAgentActs extends Fake implements AgentActHost {
  @override
  bool get webcamAvailable => false;

  @override
  bool get esp32Available => false;

  @override
  bool get observantAvailable => false;
}
