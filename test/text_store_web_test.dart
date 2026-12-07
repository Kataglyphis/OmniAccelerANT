@TestOn('browser')
library;

import 'package:flutter_test/flutter_test.dart';
import 'package:web/web.dart' as web;

import 'package:omni_accelerant/src/storage/text_store.dart';

void main() {
  test('the web keeps a text in local storage under the app\'s key', () async {
    const String key = 'omni_accelerant.text_store_test';
    addTearDown(() => web.window.localStorage.removeItem(key));
    final TextStore store = appTextStore('text_store_test');
    expect(await store.read(), isNull);
    await store.write('{"lightMode":true}');
    expect(web.window.localStorage.getItem(key), '{"lightMode":true}');
    expect(await appTextStore('text_store_test').read(), '{"lightMode":true}');
  });
}
