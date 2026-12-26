import 'package:flutter/foundation.dart';

import 'package:omni_accelerant/src/updates/latest_release_stub.dart'
    if (dart.library.io) 'package:omni_accelerant/src/updates/latest_release_io.dart';

/// This build's version, the first three numbers of `pubspec.yaml`; `test/pinned_artefacts_test.dart` holds them together.
const String appVersion = '2.4.0';

/// Where a person finds the files of the newest release.
final Uri latestReleasePage = Uri.parse(
  'https://github.com/Kataglyphis/OmniAccelerANT/releases/latest',
);

/// The three numbers of `2.3.0` or `v2.3.0`; `null` for anything else.
List<int>? _numbers(String version) {
  final match = RegExp(r'^v?(\d+)\.(\d+)\.(\d+)$').firstMatch(version);
  if (match == null) return null;
  return <int>[for (int i = 1; i <= 3; i++) int.parse(match.group(i)!)];
}

/// Whether [offered] is newer than [installed]; an unreadable version is not.
bool isNewerVersion(String offered, String installed) {
  final a = _numbers(offered), b = _numbers(installed);
  if (a == null || b == null) return false;
  for (int i = 0; i < 3; i++) {
    if (a[i] != b[i]) return a[i] > b[i];
  }
  return false;
}

/// Asks GitHub once per run which release is the newest, unless the person switched that off.
class UpdateCheck {
  UpdateCheck({
    this.installed = appVersion,
    this.latestRelease = fetchLatestRelease,
  });

  /// The one the About page and the saved settings share.
  static final UpdateCheck instance = UpdateCheck();

  final String installed;

  /// The newest release's tag, or `null` when GitHub names none.
  final Future<String?> Function() latestRelease;

  /// The person's switch.
  final ValueNotifier<bool> enabled = ValueNotifier<bool>(true);

  /// The newer version without its `v`; `null` while none is known.
  final ValueNotifier<String?> newer = ValueNotifier<String?>(null);

  bool _asked = false;

  Future<void> run() async {
    if (!enabled.value || _asked) return;
    _asked = true;
    try {
      final String? tag = await latestRelease();
      if (tag != null && isNewerVersion(tag, installed)) {
        newer.value = tag.replaceFirst('v', '');
      }
    } on Object catch (error) {
      // Without a network there is nothing to tell; the next visit asks again.
      _asked = false;
      debugPrint('no answer about a new version: $error');
    }
  }
}
