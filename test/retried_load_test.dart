import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:omni_accelerant/src/retried_load.dart';

void main() {
  test('a load that worked is kept, also for callers during it', () async {
    final Completer<String> module = Completer<String>();
    int loads = 0;
    final RetriedLoad<String> load = RetriedLoad<String>((int attempt) {
      loads++;
      return module.future;
    });
    expect(load.started, isFalse);
    final Future<List<String>> both = Future.wait(<Future<String>>[
      load(),
      load(),
    ]);
    expect(load.started, isTrue);
    module.complete('module');
    expect(await both, <String>['module', 'module']);
    expect(await load(), 'module');
    expect(loads, 1);
  });

  test('a failed load is forgotten and tried again', () async {
    final List<int> attempts = <int>[];
    final RetriedLoad<String> load = RetriedLoad<String>((int attempt) async {
      attempts.add(attempt);
      if (attempt == 0) throw StateError('offline');
      return 'module';
    });
    await expectLater(load(), throwsStateError);
    expect(load.started, isFalse);
    expect(await load(), 'module');
    expect(attempts, <int>[0, 1]);
  });
}
