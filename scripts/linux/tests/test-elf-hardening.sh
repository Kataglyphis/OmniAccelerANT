#!/usr/bin/env bash
# The native lane's ELF gate: the app's program and its plugin, each spec run on a hardened fixture and on one per missing property.
set -uo pipefail

# shellcheck source=scripts/linux/tests/harness-bootstrap.sh
source "$(dirname "${BASH_SOURCE[0]}")/harness-bootstrap.sh"
lane="${ELF_LANE:-${KATAGLYPHIS_REPO_ROOT}/scripts/linux/ci/lane-native-linux.sh}"
gate="$(antfrastructure_path linux/scripts/06-packaging/verify-elf-hardening.sh)" || exit 1
t_workdir

t_case "the release gates run the hub's ELF gate on the bundled program and plugin"
call="$(sed -n '/run_gate "ELF hardening" bash/,/[^\\]$/p' "${lane}")"
t_assert_contains "${call}" '"$(antfrastructure_path linux/scripts/06-packaging/verify-elf-hardening.sh)"'
program="$(grep -oE '/\$\(linux_binary_name\)\.bin:[a-z:-]+' <<< "${call}")"
plugin="$(grep -oE '/libkataglyphis_native_inference_plugin\.so:[a-z:-]+' <<< "${call}")"
t_assert_eq ":executable:no-fortify" "${program#*.bin}"
t_assert_eq ":library:no-fortify" "${plugin#*.so}"

printf 'int f(int x) { char b[64]; __builtin_memset(b, x, sizeof b); return b[x & 63]; }\nint main(int n, char **v) { (void)v; return f(n); }\n' > "${work}/f.c"
# build <name> <flags...>: the program and the plugin's stand-in, with exactly the given hardening flags.
build() {
  local name="$1"; shift
  cc -fPIE -pie -O2 "$@" -o "${work}/${name}.bin" "${work}/f.c" || return 1
  cc -shared -fPIC -O2 "$@" -o "${work}/${name}.so" "${work}/f.c"
}
build hardened -fstack-protector-all -Wl,-z,relro,-z,now || exit 1
build lazy -fstack-protector-all -Wl,-z,relro,-z,lazy || exit 1
build unprotected -fno-stack-protector -Wl,-z,relro,-z,now || exit 1
build norelro -fstack-protector-all -Wl,-z,norelro,-z,now || exit 1

t_case "the lane's specs pass hardened files and refuse each missing property"
t_assert_ok bash "${gate}" "${work}/hardened.bin${program#*.bin}" "${work}/hardened.so${plugin#*.so}"
for missing in lazy unprotected norelro; do
  t_assert_fails bash "${gate}" "${work}/${missing}.bin${program#*.bin}"
  t_assert_fails bash "${gate}" "${work}/${missing}.so${plugin#*.so}"
done

t_summary
