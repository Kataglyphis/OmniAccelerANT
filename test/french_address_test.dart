@TestOn('vm')
library;

import 'dart:convert';
import 'dart:io';

import 'package:anthology_test_support/french_address.dart';
import 'package:flutter_test/flutter_test.dart';

void main() => registerFormalFrenchTest(
  () => <String, String>{
    'app_fr.arb': (jsonDecode(
      File('lib/l10n/app_fr.arb').readAsStringSync(),
    ) as Map<String, Object?>).values.whereType<String>().join('\n'),
  },
);
