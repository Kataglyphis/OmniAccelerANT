import 'package:flutter_test/flutter_test.dart';
import 'package:omni_accelerant/src/boot/agent_self_check.dart';
import 'package:omni_accelerant/src/rust/api/text.dart';

void main() {
  final List<(String, Map<String, Object?>)> reports =
      <(String, Map<String, Object?>)>[];
  final List<(String, String)> downloads = <(String, String)>[];
  final List<TextSource> sources = <TextSource>[];
  setUp(() {
    reports.clear();
    downloads.clear();
    sources.clear();
  });

  Future<(String, int)> run(
    String provider, {
    String call = agentCheckToolCall,
    List<String> ran = const <String>[agentCheckAct],
    double threshold = agentCheckThreshold,
    Object? refused,
  }) => agentCheckCommand(
    <String>['--agent-check', '/models', provider, '/a.json'],
    init: () async {},
    writeReport: (path, report) => reports.add((path, report)),
    download: (root, name) async {
      downloads.add((root, name));
      return '$root/$name';
    },
    toolCall: (source) async {
      sources.add(source);
      if (refused != null) throw refused;
      return call;
    },
    agent: (source) async {
      sources.add(source);
      return (ran: ran, threshold: threshold);
    },
  );

  test('the downloaded model runs both turns on the asked provider, and the report says what it did', () async {
    final (String message, int code) = await run('cuda');
    expect(code, 0, reason: message);
    expect(downloads, <(String, String)>[('/models', 'qwen3_0_6b-cpu')]);
    expect(sources, hasLength(2));
    for (final TextSource source in sources) {
      expect(
        (source.modelDir, source.provider),
        ('/models/qwen3_0_6b-cpu', 'cuda'),
      );
    }
    expect(reports.single.$1, '/a.json');
    expect(reports.single.$2, <String, Object?>{
      'provider': 'cuda',
      'model': 'qwen3_0_6b-cpu',
      'tool_call': agentCheckToolCall,
      'acts': <String>[agentCheckAct],
      'threshold': agentCheckThreshold,
      'error': null,
    });
  });

  test('DirectML gets the export made for it', () async {
    expect((await run('dml')).$2, 0);
    expect(downloads.single.$2, 'qwen3_0_6b-dml');
  });

  test('a wrong call, a missing act or an unchanged app fails', () async {
    expect((await run('cuda', call: 'set_thermostat {"celsius":20}')).$2, 1);
    expect((await run('cuda', ran: const <String>[])).$2, 1);
    expect(
      (await run('cuda', ran: <String>[agentCheckAct, agentCheckAct])).$2,
      1,
    );
    expect((await run('cuda', threshold: 0.25)).$2, 1);
  });

  test('a refused provider ends in the report with its reason', () async {
    final (String message, int code) = await run(
      'migraphx',
      refused: StateError('providerUnavailable: no route'),
    );
    expect(code, 1);
    expect(message, contains('no route'));
    expect(reports.single.$2['error'], contains('no route'));
    expect(reports.single.$2['tool_call'], isNull);
  });

  test('the question offers the right tool beside a wrong one', () {
    expect(agentCheckTools.map((TextTool tool) => tool.name), <String>[
      'get_weather',
      'set_thermostat',
    ]);
  });
}
