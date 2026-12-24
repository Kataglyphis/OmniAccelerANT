#!/usr/bin/env bash
# The APK's name, permissions and signer against stub aapt2/apksigner, and the way the release key reaches Gradle.
set -uo pipefail

# shellcheck source=scripts/linux/tests/harness-bootstrap.sh
source "$(dirname "${BASH_SOURCE[0]}")/harness-bootstrap.sh"
gate="${KATAGLYPHIS_REPO_ROOT}/scripts/linux/check-apk-identity.sh"
signing="${KATAGLYPHIS_REPO_ROOT}/scripts/linux/ci/android-signing-files.sh"
t_workdir
release="$(printf 'ab%.0s' {1..32})"
other="$(printf 'cd%.0s' {1..32})"
printf 'apk' > "${work}/app.apk"
printf '# why\na.CAMERA\na.INTERNET\n' > "${work}/permissions.txt"
printf '# none yet\n' > "${work}/no-key.sha256"
printf '# pinned\n%s\n' "$(sed 's/../&:/g; s/:$//' <<< "${release^^}")" > "${work}/key.sha256"

mkdir -p "${work}/bin"
# The lines aapt2 and apksigner print, the versions' and the launchable activity's among them.
cat > "${work}/bin/aapt2" <<'STUB'
#!/usr/bin/env bash
case "$2" in
  badging) printf "package: name='org.example.app' versionCode='5'\napplication-label:'%s'\napplication-label-de:'%s'\nlaunchable-activity: name='x'  label='%s' icon=''\n" "${STUB_LABEL}" "${STUB_LABEL}" "${STUB_LABEL}" ;;
  permissions) printf 'package: org.example.app\n'; printf "uses-permission: name='%s'\n" ${STUB_PERMISSIONS}; printf 'permission: org.example.app.OWN\n' ;;
esac
STUB
cat > "${work}/bin/apksigner" <<'STUB'
#!/usr/bin/env bash
printf 'Signer #1 certificate DN: %s\nSigner #1 certificate SHA-256 digest: %s\nSigner #1 certificate SHA-1 digest: 00\n' "${STUB_DN}" "${STUB_DIGEST}"
STUB
chmod +x "${work}/bin/aapt2" "${work}/bin/apksigner"

# identity [VAR=value ...] -- <gate option...>: the gate on a debug-signed APK that is otherwise right.
identity() {
  local vars=()
  while [ "$1" != -- ]; do vars+=("$1"); shift; done
  shift
  env PATH="${work}/bin:${PATH}" STUB_LABEL=OmniAccelerANT STUB_PERMISSIONS='a.INTERNET a.CAMERA' \
    STUB_DN='C=US, O=Android, CN=Android Debug' STUB_DIGEST="${other}" "${vars[@]}" \
    bash "$gate" --apk "${work}/app.apk" --label OmniAccelerANT --permissions "${work}/permissions.txt" "$@" 2>&1
}
no_key=(--certificate "${work}/no-key.sha256")
key=(--certificate "${work}/key.sha256")
by_release=(STUB_DN='CN=OmniAccelerANT' STUB_DIGEST="${release}")

t_case "a debug-signed APK with the right name and permissions passes, and the log names its key"
t_assert_rc 0 identity -- "${no_key[@]}"
t_assert_contains "$(identity -- "${no_key[@]}")" "APK signer: a debug key (${other})"
t_case "another name fails"
t_assert_rc 1 identity STUB_LABEL=omni_accelerant -- "${no_key[@]}"
t_case "a permission nobody listed fails and is named, and so does a listed one that is gone"
t_assert_rc 1 identity STUB_PERMISSIONS='a.INTERNET a.CAMERA a.RECORD_AUDIO' -- "${no_key[@]}"
t_assert_contains "$(identity STUB_PERMISSIONS='a.INTERNET a.CAMERA a.RECORD_AUDIO' -- "${no_key[@]}")" '> a.RECORD_AUDIO'
t_assert_rc 1 identity STUB_PERMISSIONS='a.CAMERA' -- "${no_key[@]}"
t_assert_contains "$(identity STUB_PERMISSIONS='a.CAMERA' -- "${no_key[@]}")" '< a.INTERNET'
t_case "a release refuses a debug key, whether or not a release key is pinned"
t_assert_rc 1 identity -- "${no_key[@]}" --require-release-key
t_assert_rc 1 identity -- "${key[@]}" --require-release-key
t_case "a release key that no file pins yet passes a branch, with the digest to pin, and stops a release"
t_assert_rc 0 identity "${by_release[@]}" -- "${no_key[@]}"
t_assert_contains "$(identity "${by_release[@]}" -- "${no_key[@]}")" "${release}"
t_assert_rc 1 identity "${by_release[@]}" -- "${no_key[@]}" --require-release-key
t_case "the pinned key passes a release, written with colons and capitals as keytool prints it"
t_assert_rc 0 identity "${by_release[@]}" -- "${key[@]}" --require-release-key
t_case "another release key than the pinned one fails even on a branch"
t_assert_rc 1 identity STUB_DN='CN=OmniAccelerANT' STUB_DIGEST="${other}" -- "${key[@]}"
t_case "a pin that is no SHA-256, and an APK without a signer, fail"
printf 'none\n' > "${work}/bad.sha256"
t_assert_rc 1 identity -- --certificate "${work}/bad.sha256"
t_assert_rc 1 identity STUB_DIGEST= -- "${no_key[@]}"
t_case "the repository's own lists are readable by the gate"
t_assert_grep "${KATAGLYPHIS_REPO_ROOT}/android/app/apk-permissions.txt" '^android\.permission\.CAMERA$'
t_assert_rc 1 identity -- --permissions "${KATAGLYPHIS_REPO_ROOT}/android/app/apk-permissions.txt"
t_assert_rc 1 grep -q 'no SHA-256' <<< "$(identity -- --permissions "${work}/permissions.txt")"

t_case "without secrets the runner mounts no key and says so"
out="$(env -u ANDROID_KEYSTORE_BASE64 bash "$signing" "${work}/none" 2> "${work}/said")"
t_assert_eq 'docker-args=-e OMNI_REQUIRE_RELEASE_KEY=false' "$out"
t_assert_contains "$(cat "${work}/said")" 'debug key'
t_assert_rc 1 test -e "${work}/none"
t_case "the secrets become files, and neither the output nor the log holds one"
secrets=(ANDROID_KEYSTORE_BASE64="$(printf 'the key' | base64)" ANDROID_KEYSTORE_PASSWORD='pa$$ "word' ANDROID_KEY_ALIAS=omni)
out="$(env "${secrets[@]}" REQUIRE_RELEASE_KEY=true bash "$signing" "${work}/key" 2> "${work}/said")"
t_assert_eq "docker-args=-e OMNI_REQUIRE_RELEASE_KEY=true -v ${work}/key:/run/secrets/android-signing:ro" "$out"
t_assert_rc 1 grep -qF 'word' <<< "${out}$(cat "${work}/said")"
t_assert_eq 600 "$(stat -c %a "${work}/key/keystore-password")"
t_case "a keystore without its password stops the lane instead of falling back to a debug key"
t_assert_rc 1 env -u ANDROID_KEYSTORE_PASSWORD ANDROID_KEYSTORE_BASE64=eA== ANDROID_KEY_ALIAS=omni bash "$signing" "${work}/half"

# loaded <dir>: what Gradle would read after load_android_signing.
loaded() {
  bash -c 'source "$1/scripts/linux/lib/container-steps.sh" && load_android_signing "$2" \
    && printf "%s|%s|%s|%s" "${OMNI_ANDROID_KEYSTORE:-}" "${OMNI_ANDROID_KEYSTORE_PASSWORD:-}" "${OMNI_ANDROID_KEY_ALIAS:-}" "${OMNI_ANDROID_KEY_PASSWORD:-}"' \
    _ "${KATAGLYPHIS_REPO_ROOT}" "$1"
}
t_case "the lane hands Gradle the files' values, a password with odd characters whole, and nothing without them"
# shellcheck disable=SC2016 # the password itself holds the dollars.
t_assert_eq "${work}/key/keystore|"'pa$$ "word|omni|pa$$ "word' "$(loaded "${work}/key")"
t_assert_eq '|||' "$(loaded "${work}/none")"

t_summary
