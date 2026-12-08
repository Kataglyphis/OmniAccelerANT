#!/usr/bin/env bash
# The ESP32-S3 firmware lane (TP-W1.7): the Rust trees build in the family image's own Xtensa toolchain (CON309). A tree that fails fails the lane.
set -euo pipefail

repo_root="$(cd "$(dirname "${BASH_SOURCE[0]}")/../../.." && pwd)"
if [[ ! -s /opt/esp32/env.sh ]]; then
    echo "firmware lane: /opt/esp32/env.sh is missing, so this image has no ESP32 toolchains (CON309)" >&2
    exit 2
fi

# Each tree sources the environment in its own shell, so nothing leaks into the next step.
for tree in esp32-s3 esp32-s3-probe; do
    echo "=== firmware/${tree}: cargo +esp build --release --locked ==="
    (
        # shellcheck source=/dev/null
        source /opt/esp32/env.sh
        cd "${repo_root}/firmware/${tree}"
        cargo +esp build --release --locked
    )
done

# The EYE app's C++ build is not in the gate yet: its ESP-WHO lock pins esp-dl 3.2.4, and its patches target 3.3.13 (BACKLOG TP-W1.7).
if [[ "${FIRMWARE_EYE:-0}" == 1 ]]; then
    echo "=== firmware/esp32-s3-eye: the EYE app, built natively in the image (FIRMWARE_EYE=1) ==="
    ESP_NATIVE=1 bash "${repo_root}/scripts/linux/esp32/build-eye-demo.sh"
else
    echo "NOTE: firmware/esp32-s3-eye is not in the gate yet (FIRMWARE_EYE=1 builds it; BACKLOG TP-W1.7)."
fi
echo "OK: the firmware trees in the gate build"
