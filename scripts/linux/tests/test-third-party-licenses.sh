#!/usr/bin/env bash
# Copyright (c) 2026 Kataglyphis
# SPDX-License-Identifier: MIT
# Tests the inventory drift check and native coverage gate offline; regeneration with cargo is not run here.
set -uo pipefail
# shellcheck source=scripts/linux/tests/harness-bootstrap.sh
source "$(dirname "${BASH_SOURCE[0]}")/harness-bootstrap.sh"
repo="${KATAGLYPHIS_REPO_ROOT}"
t_workdir
coverage="${repo}/scripts/licenses/check-native-coverage.py"
hub=third_party/ANTfrastructure

# fresh_tree: the generator's inputs and outputs, copied so a mutation cannot touch the checkout.
fresh_tree() {
  rm -rf "$work/tree"
  mkdir -p "$work/tree/docs/source" "$work/tree/assets" "$work/tree/scripts" \
    "$work/tree/third_party/OxidANT/packaging" "$work/tree/$hub/shared" "$work/tree/$hub/linux/scripts/06-packaging"
  cp -a "${repo}/$hub/shared/licenses" "$work/tree/$hub/shared/"
  cp "${repo}/$hub/linux/scripts/06-packaging/third_party_notices_"{catalogue,core,tree}.py "$work/tree/$hub/linux/scripts/06-packaging/"
  cp -a "${repo}/scripts/licenses" "$work/tree/scripts/"
  cp -a "${repo}/assets/licenses" "$work/tree/assets/"
  cp "${repo}/docs/source/third-party-components.md" "$work/tree/docs/source/"
  cp "${repo}/pubspec.lock" "${repo}/LICENSE" "$work/tree/"
  cp "${repo}/third_party/OxidANT/Cargo.lock" "${repo}/third_party/OxidANT/LICENSE" "$work/tree/third_party/OxidANT/"
  cp "${repo}/third_party/OxidANT/packaging/cargo-license-policy.json" "$work/tree/third_party/OxidANT/packaging/"
}
check_tree() { python3 "$work/tree/scripts/licenses/generate-third-party-licenses.py" --check; }

t_case 'workspace license metadata remains truthful and parseable'
t_assert_ok python3 "${repo}/scripts/licenses/tests/test_workspace_license.py"

t_case 'the list names the source of the versions that the images hold'
t_assert_ok python3 "${repo}/scripts/licenses/tests/test_shipped_versions.py"

t_case 'the committed inventory matches its inputs'
t_assert_ok python3 "${repo}/scripts/licenses/generate-third-party-licenses.py" --check
fresh_tree
t_assert_ok check_tree

t_case 'a changed lockfile, text, chunk or page fails the drift check'
printf '\n' >> "$work/tree/third_party/OxidANT/Cargo.lock"
t_assert_fails check_tree
fresh_tree
printf '\n' >> "$work/tree/third_party/OxidANT/packaging/cargo-license-policy.json"
t_assert_fails check_tree
fresh_tree
printf '\n' >> "$work/tree/scripts/licenses/vendor/llguidance/Cargo.lock"
t_assert_fails check_tree
fresh_tree
sed -i 's/^rayon = \["dep:rayon"\]/rayon = []/' "$work/tree/scripts/licenses/vendor/llguidance/parser/Cargo.toml"
t_assert_fails check_tree
fresh_tree
printf 'altered\n' >> "$work/tree/$hub/shared/licenses/texts/standard/LGPL-2.1.txt"
t_assert_contains "$(check_tree 2>&1)" 'standard/LGPL-2.1.txt'
fresh_tree
printf 'altered\n' >> "$work/tree/LICENSE"
t_assert_contains "$(check_tree 2>&1)" 'LICENSE does not match its pinned sha256'
fresh_tree
rm "$work/tree/assets/licenses/third-party-license-texts-1.json"
t_assert_fails check_tree
fresh_tree
printf 'edited\n' >> "$work/tree/docs/source/third-party-components.md"
t_assert_fails check_tree
fresh_tree
sed -i 's/  dependency: "direct main"/  dependency: "direct dev"/' "$work/tree/pubspec.lock"
t_assert_fails check_tree

t_case 'GNU and Mozilla code names the source of the shipped version'
fresh_tree
python3 - "$work/tree/$hub/shared/licenses/native-components.json" <<'PY'
import json, pathlib, sys
path = pathlib.Path(sys.argv[1])
data = json.loads(path.read_text(encoding="utf-8"))
next(row for row in data["components"] if row["id"] == "glib")["sources"].pop("android")
path.write_text(json.dumps(data), encoding="utf-8")
PY
t_assert_contains "$(check_tree 2>&1)" 'glib: the license catalogue names no source of the version on android'
fresh_tree
sed -i 's|https://static.crates.io/crates/serialport/serialport-4.10.1.crate|https://github.com/serialport/serialport-rs|' "$work/tree/assets/licenses/third-party-licenses.json"
t_assert_contains "$(check_tree 2>&1)" 'serialport@4.10.1 (MPL-2.0): no source of this version: https://github.com/serialport/serialport-rs'

t_case 'the native table and the texts repeat nothing that the licence catalogue has'
t_assert_ok python3 "${repo}/$hub/linux/scripts/verify_native_licenses.py" "${repo}/scripts/licenses/native-components.json" --texts "${repo}/scripts/licenses/texts"

t_case 'every shipped native file needs a table entry'
mkdir -p "$work/linux/lib/gstreamer-1.0"
t_fake_elf "$work/linux/lib/libgstreamer-1.0.so.0" 62
t_fake_elf "$work/linux/lib/gstreamer-1.0/libgstapp.so" 62
t_fake_elf "$work/linux/omni_accelerant.bin" 62
t_fake_elf "$work/linux/lib/libonnxruntime_providers_shared.so" 62
t_fake_elf "$work/linux/lib/libonnxruntime_providers_cuda.so" 62
t_fake_elf "$work/linux/lib/libmigraphx-ep.so" 62
printf '{}' > "$work/linux/lib/notes.json"
t_assert_ok python3 "$coverage" --platform linux "$work/linux"
# The in-tree MIGraphX provider left the image; a package that still carries one has no table row to hide behind.
t_fake_elf "$work/linux/lib/libonnxruntime_providers_migraphx.so" 62
t_assert_fails python3 "$coverage" --platform linux "$work/linux"
rm "$work/linux/lib/libonnxruntime_providers_migraphx.so"
t_fake_elf "$work/linux/lib/libmystery.so.1" 62
t_assert_fails python3 "$coverage" --platform linux "$work/linux"
t_fake_elf "$work/linux/unnamed-elf" 62
rm "$work/linux/lib/libmystery.so.1"
t_assert_fails python3 "$coverage" --platform linux "$work/linux"
mkdir -p "$work/empty"
t_assert_fails python3 "$coverage" --platform linux "$work/empty"

t_case "every library of the hub's glibc list has an entry, as the bundled loader brings them all"
mkdir -p "$work/glibc"
while IFS= read -r name; do
  case "$name" in
    'ld-linux*.so*') for name in ld-linux-x86-64.so.2 ld-linux-aarch64.so.1; do t_fake_elf "$work/glibc/$name" 62; done ;;
    *) t_fake_elf "$work/glibc/$name" 62 ;;
  esac
done < <(grep '^[^#]' "${repo}/third_party/ANTfrastructure/linux/scripts/06-packaging/glibc-sonames.txt")
t_assert_ok test -s "$work/glibc/libc.so.6"

t_case 'the list names the source of the C library that the package holds'
t_assert_contains "$(python3 "$coverage" --platform linux "$work/glibc" 2>&1)" 'libc.so.6 states no version'
# The packages for a graphics card come from younger images than the others, so the list has both.
for version in 2.43-2ubuntu2.8 2.43-2ubuntu2.9; do
  t_fake_elf "$work/glibc/libc.so.6" 62
  printf 'GNU C Library (Ubuntu GLIBC %s) stable release version 2.43.\n' "$version" >> "$work/glibc/libc.so.6"
  t_assert_ok python3 "$coverage" --platform linux "$work/glibc"
done
for version in 2.43-2ubuntu2 2.43-2ubuntu2.81 2.43-2ubuntu3; do
  t_fake_elf "$work/glibc/libc.so.6" 62
  printf 'GNU C Library (Ubuntu GLIBC %s) stable release version 2.43.\n' "$version" >> "$work/glibc/libc.so.6"
  t_assert_contains "$(python3 "$coverage" --platform linux "$work/glibc" 2>&1)" "libc.so.6 is glibc $version"
  t_assert_fails python3 "$coverage" --platform linux "$work/glibc"
done

t_case 'Windows names match case-insensitively and an unknown DLL fails'
mkdir -p "$work/windows/gstreamer-1.0"
: > "$work/windows/OMNI_ACCELERANT.EXE"
: > "$work/windows/gstreamer-1.0/gstapp.dll"
: > "$work/windows/libcrypto-4-x64.dll"
: > "$work/windows/onnxruntime_providers_cuda.dll"
t_assert_ok python3 "$coverage" --platform windows "$work/windows"
: > "$work/windows/x264-164.dll"
t_assert_fails python3 "$coverage" --platform windows "$work/windows"

t_case 'an APK is read from its lib/ slices'
t_zip "$work/good.apk" lib/arm64-v8a/libflutter.so lib/arm64-v8a/liboxidant.so lib/arm64-v8a/libdartjni.so assets/flutter_assets/NOTICES.Z
t_assert_ok python3 "$coverage" --platform android "$work/good.apk"
t_zip "$work/bad.apk" lib/arm64-v8a/libflutter.so lib/arm64-v8a/libmystery.so
t_assert_fails python3 "$coverage" --platform android "$work/bad.apk"

t_case 'removing a table entry uncovers its files'
python3 - "${repo}/scripts/licenses/native-components.json" "$work/table.json" <<'PY'
import json
import sys

with open(sys.argv[1], encoding="utf-8") as src:
    table = json.load(src)
table["components"] = [c for c in table["components"] if c["id"] != "gstreamer"]
with open(sys.argv[2], "w", encoding="utf-8") as dst:
    json.dump(table, dst)
PY
rm "$work/linux/unnamed-elf"
t_assert_fails python3 "$coverage" --platform linux --table "$work/table.json" "$work/linux"

t_case 'the lane compares the listed versions with its image'
listed="$(python3 - "${repo}/scripts/licenses/native-components.json" <<'PY'
import json, sys
for row in json.load(open(sys.argv[1], encoding="utf-8"))["components"]:
    if "version_var" in row:
        print(f"{row['version_var']}={row['version']}")
PY
)"
image_check() { env -u ONNXRUNTIME_VERSION -u ONNXRUNTIME_GENAI_VERSION -u GSTREAMER_VERSION "$@" python3 "${repo}/scripts/licenses/generate-third-party-licenses.py" --check-image; }
mapfile -t pins <<< "$listed"
t_assert_ok image_check "${pins[@]}"
t_assert_contains "$(image_check "${pins[@]}")" 'ONNXRUNTIME_VERSION'
t_assert_contains "$(image_check "${pins[@]}")" 'ONNXRUNTIME_GENAI_VERSION'
t_assert_fails image_check "${pins[@]}" ONNXRUNTIME_VERSION=v0.0.1
t_assert_fails image_check "${pins[@]}" ONNXRUNTIME_GENAI_VERSION=v0.0.1
t_assert_fails image_check "${pins[@]}" GSTREAMER_VERSION=0.0.1
t_assert_fails image_check
t_assert_contains "$(image_check "${pins[@]}" ONNXRUNTIME_VERSION=v0.0.1 2>&1)" 'onnxruntime: this image holds v0.0.1'

t_case 'every package path runs the coverage gate and ships the inventory'
t_assert_contains "$(cat "${repo}/scripts/linux/lib/packaging-common.sh")" 'check_native_license_coverage "$bundle" linux'
t_assert_contains "$(cat "${repo}/scripts/linux/lib/container-steps.sh")" 'check_native_license_coverage "$apk" android || return 1'
omni_ps="$(cat "${repo}/scripts/windows/Package-OmniAccelerANT.ps1")"
t_assert_contains "$omni_ps" 'Assert-NativeLicenseCoverage -Path $AppDir -RepoRoot $repoRoot'
t_assert_contains "$omni_ps" "Assert-AppFolderLicense -Path \$AppDir -RepoRoot \$repoRoot -Notice 'data/flutter_assets/NOTICES.Z'"
observant_ps="$(cat "${repo}/scripts/windows/observant/Package-ObservANT.ps1")"
t_assert_contains "$observant_ps" "Assert-AppFolderLicense -Path \$final -RepoRoot \$repoRoot -Notice 'web/assets/NOTICES'"
t_assert_contains "$(cat "${repo}/scripts/linux/observant/package-observant.sh")" 'check_license_versions'
for image_ps in "$observant_ps" "$(cat "${repo}/scripts/windows/Build-Windows.ps1")" "$(cat "${repo}/scripts/windows/Build-WindowsArm64Natives.ps1")"; do
  t_assert_contains "$image_ps" 'Assert-ImageLicenseVersion -RepoRoot $'
done
for packager_ps in "$omni_ps" "$observant_ps"; do
  t_assert_contains "$packager_ps" 'Assert-AppInstallerLicense -Plan $plan -Path $plan.Msi'
  t_assert_contains "$packager_ps" 'Assert-AppInstallerLicense -Plan $plan -Path $plan.Msix'
done

t_summary
