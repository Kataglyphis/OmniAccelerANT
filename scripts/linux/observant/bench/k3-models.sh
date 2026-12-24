#!/usr/bin/env bash
# Fetch the K3 benchmark's language models by revision and checksum: 8.4 GB, or only the ones that you name.
set -euo pipefail

if [[ $# -eq 0 || "$1" == "-h" || "$1" == "--help" ]]; then
  printf 'usage: %s FOLDER [qwen3-4b] [qwen3.5-2b] [lfm2.5-8b]  (2.4, 1.2 and 4.8 GB)\n' "$0"
  exit 2
fi
folder="$1"
shift
[[ $# -gt 0 ]] || set -- qwen3-4b qwen3.5-2b lfm2.5-8b
mkdir -p "${folder}"
for name in "$@"; do
  case "${name}" in
    qwen3-4b)
      file=Qwen3-4B-Instruct-2507-Q4_0.gguf
      source=unsloth/Qwen3-4B-Instruct-2507-GGUF/resolve/a06e946bb6b655725eafa393f4a9745d460374c9
      sha=e0ba675d86ab277c61701c6793659b2ae801d95e3be791464c321e6fbf613be2
      ;;
    qwen3.5-2b)
      file=Qwen3.5-2B-Q4_0.gguf
      source=unsloth/Qwen3.5-2B-GGUF/resolve/f6d5376be1edb4d416d56da11e5397a961aca8ae
      sha=cd70221bebaee0503e0f6717e174250cd7825aa88438b3aabec9ad55731d9bb1
      ;;
    lfm2.5-8b)
      file=LFM2.5-8B-A1B-Q4_0.gguf
      source=LiquidAI/LFM2.5-8B-A1B-GGUF/resolve/49c14831707011e64d70b2ebd8462ba08d608434
      sha=48ed1465d761311b2fd57b7fb46cf969a20b3a8281945b04e10f52bd1609e715
      ;;
    *)
      printf 'No model is called %s.\n' "${name}" >&2
      exit 2
      ;;
  esac
  if [[ ! -f "${folder}/${file}" ]]; then
    curl -fL --retry 3 -C - -o "${folder}/${file}.part" "${HUGGING_FACE:-https://huggingface.co}/${source}/${file}"
    printf '%s  %s\n' "${sha}" "${folder}/${file}.part" | sha256sum --quiet -c -
    mv "${folder}/${file}.part" "${folder}/${file}"
  fi
  printf '%s\n' "${folder}/${file}"
done
