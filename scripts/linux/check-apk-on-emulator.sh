#!/usr/bin/env bash
# The ABI gate proves what the APK holds; this proves it runs on the image's AVD, plugin and GStreamer included.
set -euo pipefail

apk=""
package=""
# Two failing sources may each wait 15 s (gstreamer_native.cpp's wait_for_state) before videotestsrc plays.
seconds=45
detect_seconds=120
detect_photo=""
# shellcheck source=scripts/linux/lib/entry-options.sh
source "$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)/lib/entry-options.sh"
parse_entry_options '--apk FILE --package APPLICATION_ID [--seconds N] [--detect-seconds N] [--detect-photo FILE]' '' \
  '--apk=apk:a path' '--package=package:an application id' '--seconds=seconds:a number' \
  '--detect-seconds=detect_seconds:a number' '--detect-photo=detect_photo:a path' -- "$@"

if [ -z "$apk" ] || [ -z "$package" ]; then
  printf 'Error: --apk and --package are required\n' >&2
  exit 2
fi
# A CRLF checkout once handed in "id\r", which every adb query then silently missed.
case "$package" in
  *[!A-Za-z0-9_.]*)
    printf 'Error: --package %q is not an application id\n' "$package" >&2
    exit 2
    ;;
esac
if [ ! -f "$apk" ]; then
  printf 'Error: no APK at %s\n' "$apk" >&2
  exit 1
fi
if [ -n "$detect_photo" ] && [ ! -f "$detect_photo" ]; then
  printf 'Error: no photo at %s\n' "$detect_photo" >&2
  exit 1
fi

adb="$(command -v adb || printf '%s/platform-tools/adb' "${ANDROID_HOME:?ANDROID_HOME is not set}")"
serial="emulator-${AVD_PORT:-5554}"
logcat="$(mktemp)"
logcat_pid=""
fail() {
  printf 'FAIL %s\n' "$1" >&2
  return 1
}
cleanup() {
  [ -z "$logcat_pid" ] || kill "$logcat_pid" 2>/dev/null || true
  android-avd.sh stop >/dev/null 2>&1 || true
  rm -f "$logcat"
}
trap cleanup EXIT

# The app's own --detect-check on a photo, as the desktop packages run it; its verdict comes over logcat.
detect_check() {
  local photo="/data/local/tmp/${detect_photo##*/}" uid="" cats="" needed=""
  "$adb" -s "$serial" shell am force-stop "$package"
  # .SelfCheck is not exported: only root may start it, and for the same reason Flutter takes its arguments in a release.
  for _ in $(seq 1 30); do
    # A busy adbd closes the connection and adb exits 1, so the uid decides.
    "$adb" -s "$serial" root || true
    "$adb" -s "$serial" wait-for-device
    uid="$("$adb" -s "$serial" shell id -u 2>/dev/null | tr -d '\r' || true)"
    [ "$uid" != 0 ] || break
    sleep 1
  done
  [ "$uid" = 0 ] || fail "adb has no root on ${serial} (uid '${uid}'), so nothing may start ${package}/.SelfCheck"
  "$adb" -s "$serial" push "$detect_photo" "$photo"
  "$adb" -s "$serial" shell chmod 644 "$photo"
  "$adb" -s "$serial" logcat -c
  "$adb" -s "$serial" logcat -v threadtime > "$logcat" 2>/dev/null &
  logcat_pid=$!
  "$adb" -s "$serial" shell am start -n "${package}/.SelfCheck" --esal dart_entrypoint_args "--detect-check,${photo}"
  for _ in $(seq 0 "$detect_seconds"); do
    ! grep -q 'Detect check' "$logcat" || break
    sleep 1
  done
  kill "$logcat_pid" 2>/dev/null || true
  wait "$logcat_pid" 2>/dev/null || true
  logcat_pid=""
  read -r cats needed < <(sed -nE 's/.*Detect check: ([0-9]+) cat.*at least ([0-9]+) required.*/\1 \2/p' "$logcat") || true
  if [ -z "$cats" ] || [ "$cats" -lt "$needed" ]; then
    printf -- '--- logcat, the check'"'"'s lines, last 40\n' >&2
    grep -E " flutter |Detect check|ActivityTaskManager|onnxruntime|oxidant|AndroidRuntime|Fatal signal|${package}" "$logcat" | tail -n 40 >&2 || true
    fail "$package found '${cats:-no answer}' cat(s) in ${detect_photo##*/} within ${detect_seconds}s"
  fi
  printf 'Detect check: %s cat(s) in %s, at least %s required\n' "$cats" "${detect_photo##*/}" "$needed"
}

# An arm64 app reads two cores in /proc/cpuinfo here; if sysfs has more, the image's ONNX Runtime dies as it loads (TP-W5.3).
AVD_CORES=2 android-avd.sh start
# -g grants the camera, so the Live page's start runs the plugin's create, its JNI and gst_init.
"$adb" -s "$serial" install -r -g --abi arm64-v8a "$apk"

# The device lists x86_64 first: without --abi an x86_64 slice would win, and the plugin exists for arm64 only.
abi="$("$adb" -s "$serial" shell dumpsys package "$package" | tr -d '\r' | sed -n 's/.*primaryCpuAbi=\([^ ]*\).*/\1/p' | head -n 1)"
[ "$abi" = "arm64-v8a" ] || fail "$package installed as '${abi:-nothing}', not arm64-v8a"

activity="$("$adb" -s "$serial" shell cmd package resolve-activity --brief -c android.intent.category.LAUNCHER "$package" | tr -d '\r' | tail -n 1)"
case "$activity" in
  */*) ;;
  *) fail "$package has no launcher activity (resolve-activity said '${activity}')" ;;
esac

"$adb" -s "$serial" logcat -c
# Streamed from the start: a fresh emulator's ring buffer had dropped the plugin's first lines by the end (run 44813920781).
"$adb" -s "$serial" logcat -v threadtime > "$logcat" 2>/dev/null &
logcat_pid=$!
"$adb" -s "$serial" shell am start -W -n "$activity"
sleep "$seconds"
# TP-W5.3: the first detected frame; ARM code under the x86_64 AVD's translation loads the model slowly.
for _ in $(seq 1 "$detect_seconds"); do
  grep -qE 'frame detection: [a-z]+ on ' "$logcat" && break
  sleep 1
done
pid="$("$adb" -s "$serial" shell pidof "$package" | tr -d '\r' || true)"
# A second for adb to hand over its last lines before the stream ends.
sleep 1
kill "$logcat_pid" 2>/dev/null || true
wait "$logcat_pid" 2>/dev/null || true
logcat_pid=""

# Only the app's own crashes count: a system process may die on a fresh emulator without it being ours.
crash_pattern="Process: ${package}|ANR in ${package}|ndk_translation: Undefined instruction"
[ -z "$pid" ] || crash_pattern="${crash_pattern}|Fatal signal .* pid ${pid} "
crashes="$(grep -E -B2 "$crash_pattern" "$logcat" || true)"
if [ -z "$pid" ] || [ -n "$crashes" ]; then
  printf '%s\n' "$crashes" >&2
  # A tombstone opens with the signal, the abort message and the crashed thread; every other thread's stack follows.
  printf -- '--- logcat, the app'"'"'s tombstone, first 90\n' >&2
  awk -v app="Cmdline: ${package}" 'index($0, app) { found = 1 } found && /DEBUG +:/ && shown++ < 90' "$logcat" >&2
  printf -- '--- logcat, the app'"'"'s lines, last 60\n' >&2
  grep -E " flutter |KataglyphisGStreamer|onnxruntime|oxidant|Fatal signal|ndk_translation|AndroidRuntime|lowmemorykiller|${package}" "$logcat" | grep -vE 'DEBUG +:' | tail -n 60 >&2 || true
  fail "$package did not stay up ${seconds}s on ${serial} (pid '${pid}')"
fi
# An APK whose library cannot load, or whose create fails, stays up too: the plugin's own lines decide.
plugin_faults="$(grep -E 'Create failed|UnsatisfiedLinkError' "$logcat" || true)"
# A bus error the source chain recovers from is the chain at work (run 44842086289); one no later PLAYING follows is a fault.
last_bus_error="$(grep -n 'bus error' "$logcat" | tail -n 1 | cut -d: -f1)" || true
# awk, not sed | grep -q: under pipefail grep's early exit leaves sed a SIGPIPE on a long log (run 44901902135).
if [ -n "$last_bus_error" ] && ! awk -v from="$last_bus_error" 'NR > from && /play set_state\(PLAYING\): SUCCESS/ { found = 1 } END { exit !found }' "$logcat"; then
  plugin_faults="${plugin_faults}${plugin_faults:+$'\n'}$(grep 'bus error' "$logcat")"
fi
plugin_problem=""
grep -q 'GStreamer initialized' "$logcat" || plugin_problem="no 'GStreamer initialized': create, the JNI or gst_init did not run"
if [ -z "$plugin_problem" ] && ! grep -q 'play set_state(PLAYING): SUCCESS' "$logcat"; then
  plugin_problem="no source reached PLAYING in ${seconds}s (no 'play set_state(PLAYING): SUCCESS')"
fi
if [ -z "$plugin_problem" ] && [ -n "$plugin_faults" ]; then plugin_problem="a fault in the plugin's lines above"; fi
if [ -n "$plugin_problem" ]; then
  printf '%s\n' "$plugin_faults" >&2
  printf -- '--- logcat, the plugin'"'"'s last 40 lines\n' >&2
  grep -E 'KataglyphisGStreamer|GStreamer' "$logcat" | tail -n 40 >&2
  fail "$package's plugin on ${serial}: ${plugin_problem}"
fi
# TP-W5.3: the Live page's detector ran on a frame; with the chain ORT in the APK it must be ORT, never tract.
detection="$(awk 'match($0, /frame detection: [a-z]+ on [^,]+/) { print substr($0, RSTART, RLENGTH); exit }' "$logcat")"
if [ -z "$detection" ]; then
  printf -- '--- logcat, the app'"'"'s Dart and plugin lines, last 40\n' >&2
  grep -E ' flutter |frame detection|latestFrame|detectorModel' "$logcat" | tail -n 40 >&2 || true
  fail "$package detected no frame in $((seconds + detect_seconds))s (no 'frame detection: <backend> on <EP>' line)"
fi
# zipfile, not unzip: an image without unzip would skip this silently.
if python3 -I -c 'import sys, zipfile; sys.exit("lib/arm64-v8a/libonnxruntime.so" not in zipfile.ZipFile(sys.argv[1]).namelist())' "$apk" 2>/dev/null; then
  case "$detection" in
    'frame detection: ort on xnnpack'* | 'frame detection: ort on cpu'*) ;;
    *) fail "$package ran '${detection}', not ORT on xnnpack or cpu, though the APK carries libonnxruntime.so" ;;
  esac
fi
printf '%s\n' "$detection"
# threadtime format: the third field is the pid.
printf 'OK %s stayed up %ss on %s as arm64-v8a (pid %s, %s logcat line(s) of its own, first PLAYING at %s)\n' \
  "$package" "$seconds" "$serial" "$pid" "$(awk -v p="$pid" '$3 == p' "$logcat" | wc -l)" \
  "$(awk '/play set_state\(PLAYING\): SUCCESS/ { print $2; exit }' "$logcat")"
[ -z "$detect_photo" ] || detect_check
