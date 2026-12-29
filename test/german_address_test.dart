@TestOn('vm')
library;

import 'dart:convert';
import 'dart:io';

import 'package:anthology_test_support/german_address.dart';
import 'package:flutter_test/flutter_test.dart';

void main() => registerInformalGermanTest(
  () => <String, String>{
    'app_de.arb': (jsonDecode(
      File('lib/l10n/app_de.arb').readAsStringSync(),
    ) as Map<String, Object?>).values.whereType<String>().join('\n'),
  },
);
