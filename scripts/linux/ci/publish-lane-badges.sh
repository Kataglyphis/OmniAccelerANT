#!/usr/bin/env bash
# Writes each lane's last result to <pages>/badges/<lane>.json, the shields.io endpoint files the README reads. A skipped lane keeps its last result. Usage: publish-lane-badges.sh <pages dir> <lane>=<result>...
set -euo pipefail

pages="${1:?usage: publish-lane-badges.sh <pages dir> <lane>=<result>...}"
shift
stamp="$(date -u +%Y-%m-%d)"
mkdir -p "${pages}/badges"
for pair in "$@"; do
  lane="${pair%%=*}"
  result="${pair#*=}"
  case "${lane}" in
    linux-arm64) label="Linux arm64" ;;
    windows-x64) label="Windows x64" ;;
    windows-arm64) label="Windows arm64" ;;
    android) label="Android" ;;
    web) label="Web" ;;
    gpu-lin) label="Linux GPU" ;;
    gpu-win) label="Windows GPU" ;;
    *) echo "publish-lane-badges: no lane ${lane}" >&2; exit 2 ;;
  esac
  case "${result}" in
    success) message="passed ${stamp}"; color=brightgreen ;;
    failure | cancelled) message="failed ${stamp}"; color=red ;;
    skipped) continue ;;
    *) echo "publish-lane-badges: ${lane} has the result '${result}'" >&2; exit 2 ;;
  esac
  printf '{"schemaVersion":1,"label":"%s","message":"%s","color":"%s"}\n' "${label}" "${message}" "${color}" \
    > "${pages}/badges/${lane}.json"
done
