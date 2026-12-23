#!/usr/bin/env bash
# The plugin's Kotlin and its JVM test, without the APK (BACKLOG, Android: the faster Kotlin loop). Prints how long it took.
set -euo pipefail

repo_root="$(cd "$(dirname "${BASH_SOURCE[0]}")/../../.." && pwd)"
cd "${repo_root}"
start=$SECONDS
flutter config --enable-android >/dev/null
flutter pub get >/dev/null
# Writes android/gradlew, which git ignores; it builds nothing.
flutter build apk --config-only >/dev/null
(cd android && ./gradlew :kataglyphis_native_inference:testDebugUnitTest --console=plain)
echo "OK: the plugin's JVM test passed in $((SECONDS - start)) s, without the APK"
