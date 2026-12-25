@TestOn('vm')
library;

import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:omni_accelerant/third_party_licenses.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test(
    'the shipped inventory lists native code and crates with their texts',
    () async {
      addTearDown(LicenseRegistry.reset);
      registerThirdPartyLicenses();
      final entries = await LicenseRegistry.licenses.toList();
      String textOf(String package) => entries
          .firstWhere((entry) => entry.packages.contains(package))
          .paragraphs
          .map((paragraph) => paragraph.text)
          .join('\n');

      expect(
        textOf('GStreamer'),
        contains('GNU LESSER GENERAL PUBLIC LICENSE'),
      );
      expect(textOf('Fraunhofer FDK AAC'), contains('Fraunhofer'));
      expect(
        textOf('LAME'),
        allOf(
          contains('Copyright 1988, 1993 Ron Mayer; 1999 Albert L. Faber'),
          contains('Parts: LGPL-2.0-or-later (the library); LGPL-2.1-or-later'),
        ),
      );
      expect(
        textOf('GNU C Library'),
        contains('Source: https://launchpad.net/ubuntu/+source/glibc/'),
      );
      expect(
        textOf('serialport 4.10.1'),
        contains(
          'Source: https://static.crates.io/crates/serialport/serialport-4.10.1.crate',
        ),
      );
      expect(
        entries.where(
          (entry) => entry.packages.any((name) => name.startsWith('serde ')),
        ),
        isNotEmpty,
      );
      expect(entries.length, greaterThan(300));
    },
  );
}
