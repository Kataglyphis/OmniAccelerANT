#!/usr/bin/env bash
# The runner's half of the APK's signature: the repository's secrets become files the container mounts, so no command line holds one.
set -euo pipefail

dir="${1:?the directory for the key is missing}"
docker_args="-e OMNI_REQUIRE_RELEASE_KEY=${REQUIRE_RELEASE_KEY:-false}"

if [ -z "${ANDROID_KEYSTORE_BASE64:-}" ]; then
  echo "The repository has no release key, so the APK gets a debug key." >&2
else
  : "${ANDROID_KEYSTORE_PASSWORD:?the keystore came without its password}"
  : "${ANDROID_KEY_ALIAS:?the keystore came without its key alias}"
  umask 077
  mkdir -p "$dir"
  base64 -d <<< "$ANDROID_KEYSTORE_BASE64" > "${dir}/keystore"
  printf '%s' "$ANDROID_KEYSTORE_PASSWORD" > "${dir}/keystore-password"
  printf '%s' "$ANDROID_KEY_ALIAS" > "${dir}/key-alias"
  # A PKCS12 keystore, keytool's default, has one password for both.
  printf '%s' "${ANDROID_KEY_PASSWORD:-$ANDROID_KEYSTORE_PASSWORD}" > "${dir}/key-password"
  docker_args+=" -v ${dir}:/run/secrets/android-signing:ro"
  echo "The APK gets the repository's release key." >&2
fi
printf 'docker-args=%s\n' "$docker_args"
