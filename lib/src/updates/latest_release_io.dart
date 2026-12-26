import 'dart:io';

import 'package:omni_accelerant/src/updates/update_check.dart';

/// The tag that GitHub's `releases/latest` leads to; the redirect names it, without the API and its rate limit.
Future<String?> fetchLatestRelease() async {
  final client = HttpClient()..connectionTimeout = const Duration(seconds: 10);
  try {
    final HttpClientRequest request = await client.headUrl(latestReleasePage);
    request.followRedirects = false;
    final HttpClientResponse response = await request.close().timeout(
      const Duration(seconds: 10),
    );
    await response.drain<void>();
    return releaseTagOf(response.headers.value(HttpHeaders.locationHeader));
  } finally {
    client.close(force: true);
  }
}

/// The tag at the end of a release page's address.
String? releaseTagOf(String? location) =>
    RegExp(r'/releases/tag/([^/?#]+)$').firstMatch(location ?? '')?.group(1);
