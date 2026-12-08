#!/usr/bin/env bash
# The firmware lane refuses an image without the ESP32 toolchains, before it builds anything. See docs/source/esp32.md#the-firmware-lane
set -u

here="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
fail=0
out="$(bash "${here}/../esp32/build-firmware-lane.sh" 2>&1)"
rc=$?
if [[ -s /opt/esp32/env.sh ]]; then
    echo "SKIP: this host has the toolchains; the lane itself is proved by its container run"
    exit 0
fi
[[ $rc -eq 2 ]] || { echo "FAIL: exit $rc, want 2"; fail=1; }
case "$out" in *"/opt/esp32/env.sh is missing"*) ;; *) echo "FAIL: no refusal named: $out"; fail=1 ;; esac

out="$(ESP_NATIVE=1 bash "${here}/../esp32/build-eye-demo.sh" 2>&1)"
rc=$?
[[ $rc -eq 2 ]] || { echo "FAIL: the native EYE build without the toolchains exits $rc, want 2"; fail=1; }
case "$out" in *"ESP_NATIVE=1 needs the family image's toolchains"*) ;; *) echo "FAIL: no native refusal named: $out"; fail=1 ;; esac

[[ $fail -eq 0 ]] && echo "OK: the firmware lane and the native EYE build refuse an image without the toolchains"
exit $fail
