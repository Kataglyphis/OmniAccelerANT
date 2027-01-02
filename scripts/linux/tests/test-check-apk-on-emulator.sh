#!/usr/bin/env bash
# The emulator gate against stub adb/android-avd.sh: one green run, and each way it must go red.
set -uo pipefail

# shellcheck source=scripts/linux/tests/harness-bootstrap.sh
source "$(dirname "${BASH_SOURCE[0]}")/harness-bootstrap.sh"
gate="${KATAGLYPHIS_REPO_ROOT}/scripts/linux/check-apk-on-emulator.sh"
work="$(mktemp -d)"
trap 'rm -rf "${work}"' EXIT
pkg="org.example.app"
printf 'apk' > "${work}/app.apk"

mkdir -p "${work}/bin"
# Answers like a booted emulator; STUB_* pick the device's state, and every call is logged.
cat > "${work}/bin/adb" <<'EOF'
#!/usr/bin/env bash
printf 'adb %s\n' "$*" >> "${STUB_CALLS}"
[ "$1" = -s ] && shift 2
# The first STUB_ROOT_FAILS calls of adb root end as on a busy adbd.
rooted() { [ "$(grep -c ' root$' "${STUB_CALLS}")" -gt "${STUB_ROOT_FAILS:-0}" ]; }
case "$1 ${2:-}" in
  "install "*) exit 0 ;;
  "logcat -c") exit 0 ;;
  "root "*) rooted || { printf 'adb: unable to connect for root: closed\n' >&2; exit 1; } ;;
  "wait-for-device "*) exit 0 ;;
  "push "*) exit "${STUB_PUSH_RC:-0}" ;;
  "shell chmod") exit 0 ;;
  "shell id") if rooted; then printf '%s\n' "${STUB_UID:-0}"; else printf '2000\n'; fi ;;
  "logcat -v") if grep -q ' root$' "${STUB_CALLS}"; then printf '%b' "${STUB_CHECK:-}"; exit 0; fi
    printf '%b' "${STUB_LOGCAT:-}"; [ -z "${STUB_FILLER:-}" ] || seq "${STUB_FILLER}" | sed 's/^/I chatty  : line /'
    [ -z "${STUB_LATE:-}" ] || { sleep 2; printf '%b' "${STUB_LATE}"; } ;;
  "shell dumpsys") printf '  primaryCpuAbi=%s\n' "${STUB_ABI}" ;;
  "shell cmd") printf 'priority=0 preferredOrder=0\n%s\n' "${STUB_ACTIVITY}" ;;
  "shell am") exit 0 ;;
  "shell pidof") [ -n "${STUB_PID}" ] && printf '%s\n' "${STUB_PID}" ;;
  *) printf 'stub adb: unexpected %s\n' "$*" >&2; exit 3 ;;
esac
EOF
cat > "${work}/bin/android-avd.sh" <<'EOF'
#!/usr/bin/env bash
printf 'avd %s cores=%s\n' "$1" "${AVD_CORES:-}" >> "${STUB_CALLS}"
[ "$1" = start ] && exit "${STUB_BOOT_RC:-0}"
exit 0
EOF
chmod +x "${work}/bin/adb" "${work}/bin/android-avd.sh"
export PATH="${work}/bin:${PATH}" STUB_CALLS="${work}/calls"

# What a healthy start logs: the plugin's gst_init ran (gstreamer_native.cpp's "GStreamer initialized"), then a source played.
initialized='I KataglyphisGStreamer: Registered 42 GStreamer plugins\nI KataglyphisGStreamer: GStreamer initialized\n'
played="${initialized}11-28 10:00:31.250  4242  4250 I KataglyphisGStreamer: play set_state(PLAYING): SUCCESS\n"
# TP-W5.3: then the Live page's detector ran on a frame (android_frame_detection.dart).
detected='I flutter : frame detection: ort on xnnpack · deim_dfine_n_coco.onnx, 0 box(es) in a 320x240 frame\n'
healthy="${played}${detected}"
# An APK that carries the chain ORT, where only ORT may detect.
python3 -I -c 'import sys, zipfile; zipfile.ZipFile(sys.argv[1], "w").writestr("lib/arm64-v8a/libonnxruntime.so", "")' "${work}/ort.apk"

# emulator [VAR=value ...]: the gate's rc on a healthy device, each VAR overriding one thing; 99 when the AVD was left running.
emulator() {
  local rc=0 apk="${work}/app.apk" detect=0 arg photo=()
  # The gate's own arguments, so they are read here rather than handed to env.
  for arg in "$@"; do
    [[ "$arg" == STUB_APK=* ]] && apk="${arg#STUB_APK=}"
    [[ "$arg" == DETECT_SECONDS=* ]] && detect="${arg#DETECT_SECONDS=}"
    [[ "$arg" == DETECT_PHOTO=* ]] && photo=(--detect-photo "${arg#DETECT_PHOTO=}")
  done
  : > "${STUB_CALLS}"
  env STUB_ABI=arm64-v8a STUB_ACTIVITY="${pkg}/.MainActivity" STUB_PID=4242 STUB_LOGCAT="${healthy}" "$@" \
    bash "$gate" --apk "${apk}" --package "$pkg" --seconds 0 --detect-seconds "${detect}" "${photo[@]}" || rc=$?
  # Every path that started the AVD must stop it, or the next lane step inherits a running emulator.
  if grep -q '^avd start' "${STUB_CALLS}" && ! grep -q '^avd stop' "${STUB_CALLS}"; then
    printf 'the AVD was left running\n'
    return 99
  fi
  return "${rc}"
}

t_case "the app stays up as arm64-v8a, and the OK line says when a source first played"
t_assert_rc 0 emulator
t_assert_contains "$(emulator 2>&1)" 'first PLAYING at 10:00:31.250'
t_assert_contains "$(emulator 2>&1)" 'frame detection: ort on xnnpack'
t_case "the emulator has the two cores that an arm64 app reads"
t_assert_rc 0 grep -qx 'avd start cores=2' "${STUB_CALLS}"
t_case "a source played, but no frame was detected (TP-W5.3)"
t_assert_rc 1 emulator STUB_LOGCAT="${played}"
t_assert_contains "$(emulator STUB_LOGCAT="${played}I flutter : frame detection: this APK ships no detector\n" 2>&1)" 'detected no frame'
t_case "the line that names the model does not end the wait for a detection"
t_assert_rc 0 emulator DETECT_SECONDS=20 STUB_LATE="${detected}" STUB_LOGCAT="${played}I flutter : frame detection: the model is /data/m.onnx\n"
t_case "an APK without the chain ORT may detect on tract"
t_assert_rc 0 emulator STUB_LOGCAT="${played}I flutter : frame detection: tract on cpu, 0 box(es) in a 320x240 frame\n"
t_case "an APK with the chain ORT must detect on ORT's xnnpack or cpu"
t_assert_rc 0 emulator STUB_APK="${work}/ort.apk"
t_assert_rc 0 emulator STUB_APK="${work}/ort.apk" STUB_LOGCAT="${played}I flutter : frame detection: ort on cpu, 1 box(es) in a 320x240 frame\n"
t_assert_rc 1 emulator STUB_APK="${work}/ort.apk" STUB_LOGCAT="${played}I flutter : frame detection: tract on cpu, 0 box(es) in a 320x240 frame\n"
t_case "GStreamer initialized but no source reached PLAYING in the window"
t_assert_rc 1 emulator STUB_LOGCAT="${initialized}E KataglyphisGStreamer: setPipeline failed: no element ahcsrc\n"
t_assert_contains "$(emulator STUB_LOGCAT="${initialized}" 2>&1)" 'no source reached PLAYING'
t_case "that install granted the camera, so the start reached the plugin"
t_assert_rc 0 grep -q -- '^adb -s emulator-5554 install -r -g ' "${STUB_CALLS}"
t_case "another process's fatal signal is not the app's"
t_assert_rc 0 emulator STUB_LOGCAT="${healthy}F libc    : Fatal signal 11 (SIGSEGV) in tid 77 (surfaceflinger), pid 77 (surfaceflinger)\n"
t_case "the plugin never initialized GStreamer (create, JNI or gst_init did not run)"
t_assert_rc 1 emulator STUB_LOGCAT='I ActivityManager: Displayed org.example.app/.MainActivity\n'
t_case "the plugin's library did not load"
t_assert_rc 1 emulator STUB_LOGCAT="${healthy}E flutter : java.lang.UnsatisfiedLinkError: dlopen failed: library \"libgstreamer_android.so\" not found\n"
t_case "the plugin's create failed"
t_assert_rc 1 emulator STUB_LOGCAT="${healthy}E KataglyphisGStreamer: Create failed\n"
t_case "the pipeline's bus reported an error and no source played after it"
t_assert_rc 1 emulator STUB_LOGCAT="${healthy}E KataglyphisGStreamer: bus error: Internal data stream error. (no debug)\n"
t_case "a bus error the source chain recovers from is the chain at work"
t_assert_rc 0 emulator STUB_LOGCAT="${healthy}E KataglyphisGStreamer: bus error: Internal data stream error.\nI KataglyphisGStreamer: play set_state(PLAYING): SUCCESS\n"
t_case "a recovery still counts when a long log follows it"
t_assert_rc 0 emulator STUB_FILLER=200000 STUB_LOGCAT="${healthy}E KataglyphisGStreamer: bus error: Internal data stream error.\nI KataglyphisGStreamer: play set_state(PLAYING): SUCCESS\n"
t_case "a PLAYING before the last bus error does not excuse it"
t_assert_rc 1 emulator STUB_LOGCAT="${healthy}I KataglyphisGStreamer: play set_state(PLAYING): SUCCESS\nE KataglyphisGStreamer: bus error: late\n"
t_case "the app is gone after the wait"
t_assert_rc 1 emulator STUB_PID=
t_case "a dead app's report shows how its crash began, not only the other threads' stacks"
tombstone="F DEBUG   : Cmdline: ${pkg}\nF DEBUG   : signal 6 (SIGABRT)\nF DEBUG   : Abort message: 'no such model'\nF DEBUG   :   #00 pc 0001 libfirst.so\n"
others="$(seq 300 | sed 's/.*/F DEBUG   :   #01 pc 0002 libother.so\\n/' | tr -d '\n')"
report="$(emulator STUB_PID= STUB_LOGCAT="${healthy}F DEBUG   : Cmdline: com.android.other\n${tombstone}${others}" 2>&1)"
t_assert_contains "${report}" "Abort message: 'no such model'"
t_assert_contains "${report}" 'libfirst.so'
t_assert_rc 1 grep -q 'com.android.other' <<< "${report}"
t_assert_contains "${report}" 'I flutter : frame detection: ort on xnnpack'
t_case "the app crashed in Java while a pid lingers"
t_assert_rc 1 emulator STUB_LOGCAT="E AndroidRuntime: FATAL EXCEPTION: main\nE AndroidRuntime: Process: ${pkg}, PID: 4242\n"
t_case "the app took a fatal signal"
t_assert_rc 1 emulator STUB_LOGCAT='F libc    : Fatal signal 4 (SIGILL), code 1 in tid 4250 (1.ui), pid 4242 (example.app)\n'
t_case "the arm64 translator met an unknown instruction"
t_assert_rc 1 emulator STUB_LOGCAT='E ndk_translation: Undefined instruction 0x7ee1b800\n'
t_case "installed as x86_64"
t_assert_rc 1 emulator STUB_ABI=x86_64
t_case "no launcher activity"
t_assert_rc 1 emulator STUB_ACTIVITY='No activity found'
t_case "the emulator does not boot"
t_assert_rc 1 emulator STUB_BOOT_RC=1

printf 'jpeg' > "${work}/two_cats.jpg"
# checked [VAR=value ...]: a healthy run with the photo; STUB_CHECK is the self-check's own logcat.
checked() { emulator DETECT_PHOTO="${work}/two_cats.jpg" "$@"; }
found='I flutter : Detect check: 2 cat(s) at score 0.4 or more, at least 2 required.\n'
t_case "the release APK finds both cats of the photo (TP-W5.10)"
t_assert_rc 0 checked STUB_CHECK="${found}"
t_assert_contains "$(checked STUB_CHECK="${found}" 2>&1)" 'Detect check: 2 cat(s) in two_cats.jpg'
t_case "the photo goes through root to the alias no other app can start"
t_assert_rc 0 grep -qF -- "shell am start -n ${pkg}/.SelfCheck --esal dart_entrypoint_args --detect-check,/data/local/tmp/two_cats.jpg" "${STUB_CALLS}"
t_assert_rc 0 grep -qx 'adb -s emulator-5554 shell chmod 644 /data/local/tmp/two_cats.jpg' "${STUB_CALLS}"
t_case "one cat is too few"
t_assert_rc 1 checked STUB_CHECK='I flutter : Detect check: 1 cat(s) at score 0.4 or more, at least 2 required.\n'
t_case "a check that fails is a failure, with its reason in the report"
t_assert_rc 1 checked STUB_CHECK='I flutter : Detect check failed: this APK ships no detector\n'
t_assert_contains "$(checked STUB_CHECK='I flutter : Detect check failed: this APK ships no detector\n' 2>&1)" 'ships no detector'
t_case "a check that never answers is a failure"
t_assert_rc 1 checked STUB_CHECK='I ActivityTaskManager: START u0\n'
t_case "a busy adbd that closes the first root call is asked again"
t_assert_rc 0 checked STUB_ROOT_FAILS=1 STUB_CHECK="${found}"
t_case "no root on the device, or a photo that does not arrive, is a failure"
t_assert_rc 1 checked STUB_UID=2000 STUB_CHECK="${found}"
t_assert_rc 1 checked STUB_PUSH_RC=1 STUB_CHECK="${found}"
t_case "a photo that is not there fails before the emulator starts"
t_assert_rc 1 emulator DETECT_PHOTO="${work}/none.jpg"
t_assert_rc 1 grep -q '^avd start' "${STUB_CALLS}"
t_case "the alias of the check is not exported, so no other app hands the app arguments"
t_assert_grep "${KATAGLYPHIS_REPO_ROOT}/android/app/src/main/AndroidManifest.xml" 'android:name="\.SelfCheck" android:exported="false"'

t_case "--package missing is a usage error"
t_assert_rc 2 bash "$gate" --apk "${work}/app.apk"
t_case "a CR in --package is a usage error"
t_assert_rc 2 bash "$gate" --apk "${work}/app.apk" --package "${pkg}"$'\r'

t_summary
