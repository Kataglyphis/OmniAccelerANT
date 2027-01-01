import 'package:anthology/latest_release_stub.dart'
    if (dart.library.io) 'package:anthology/latest_release_io.dart';
import 'package:anthology/update_check.dart' as shared;

export 'package:anthology/update_check.dart'
    show LatestReleaseFetcher, isNewerVersion, releaseTagOf;

/// This build's version, the first three numbers of `pubspec.yaml`; `test/pinned_artefacts_test.dart` holds them together.
const String appVersion = '2.7.0';

/// Where a person finds the files of the newest release.
final Uri latestReleasePage = Uri.parse(
  'https://github.com/Kataglyphis/OmniAccelerANT/releases/latest',
);

final Uri _releasePage = latestReleasePage;

/// Asks GitHub once per run which release is the newest, unless the person switched that off.
class UpdateCheck extends shared.UpdateCheck {
  UpdateCheck({
    super.installed = appVersion,
    super.latestRelease = fetchLatestRelease,
    super.requestTimeout = const Duration(seconds: 10),
  }) : super(latestReleasePage: _releasePage);

  /// The one the About page and the saved settings share.
  static final UpdateCheck instance = UpdateCheck();
}
