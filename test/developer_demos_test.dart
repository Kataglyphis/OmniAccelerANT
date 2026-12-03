import 'package:flutter_test/flutter_test.dart';
import 'package:omni_accelerant/src/developer_demos.dart';

void main() {
  test('a default build shows none of the developer demos', () {
    expect(developerDemos, isFalse);
  });
}
