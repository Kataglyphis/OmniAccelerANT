#!/usr/bin/env bash
# run_text_check against a fake app: a model that does not decode, or a missing model that does not exit 1, fails it.
set -euo pipefail
# shellcheck source=scripts/linux/tests/fixture-common.sh
source "$(dirname "${BASH_SOURCE[0]}")/fixture-common.sh"
root="$(fixture_root)"
fixture_xvfb_workdir
fixture_stub "$work/app" <<'STUB'
[[ $# == 2 && "$1" == --text-check ]]
if [[ ! -d "$2" ]]; then
  printf 'missing\n' >> "$SEEN"
  exit "${FAKE_MISSING_RC:-1}"
fi
printf 'model\n' >> "$SEEN"
exit "${FAKE_MODEL_RC:-0}"
STUB
chmod +x "$work/app"
mkdir -p "$work/tiny"
export PATH="$work/bin:$PATH" SEEN="$work/seen"
failures=0

expect() {
  local want=$1 label=$2 rc=0
  shift 2
  : > "$SEEN"
  env "$@" bash -c 'source "$1/scripts/linux/lib/container-steps.sh"; run_text_check "$2" "$3"' _ "$root" "$work/app" "$work/tiny" > "$work/out" 2>&1 || rc=$?
  if { [[ $want == pass ]] && [[ $rc -ne 0 ]]; } || { [[ $want == fail ]] && [[ $rc -eq 0 ]]; }; then
    echo "FAIL: $label (rc $rc)"; cat "$work/out"; failures=$((failures + 1))
  else
    echo "ok: $label"
  fi
}

expect pass 'the model decodes and a missing one exits 1' FAKE_MODEL_RC=0
grep -qx model "$SEEN" && grep -qx missing "$SEEN" || { echo 'FAIL: both directories were not checked'; failures=$((failures + 1)); }
expect fail 'a model that does not decode fails' FAKE_MODEL_RC=1
expect fail 'a missing model that passes fails' FAKE_MISSING_RC=0
expect fail 'a missing model that crashes fails' FAKE_MISSING_RC=134
[[ $failures -eq 0 ]] || exit 1
echo 'text check wiring passed'
