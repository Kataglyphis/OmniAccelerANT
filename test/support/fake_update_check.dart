import 'package:omni_accelerant/src/updates/update_check.dart';

/// A checker that cannot use the network; [onFetch] counts or fails a route walk.
UpdateCheck fakeUpdateCheck({void Function()? onFetch}) => UpdateCheck(
  latestRelease: (Uri page, Duration timeout) async {
    onFetch?.call();
    return null;
  },
);
