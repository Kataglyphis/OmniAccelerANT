import 'dart:io';

/// PROCESSOR_ARCHITECTURE names the process, which flutter drive starts natively on a windows-11-arm runner.
bool isArm64Windows() =>
    Platform.isWindows &&
    (Platform.environment['PROCESSOR_ARCHITECTURE'] ?? '').toUpperCase() ==
        'ARM64';
