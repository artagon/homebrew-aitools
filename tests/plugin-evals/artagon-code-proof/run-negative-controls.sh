#!/bin/bash
# run-negative-controls.sh — Bash 3.2/5+ clean-room MIT & zero-write suite for artagon-code-proof.
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd -P)"
REPO_ROOT="$(cd "${SCRIPT_DIR}/../../.." && pwd -P)"
PLUGIN_DIR="${REPO_ROOT}/plugins/artagon-code-proof"
DOCTOR_SH="${PLUGIN_DIR}/skills/code-proof-setup/scripts/code-proof-doctor.sh"

TMP_WORK="$(mktemp -d "${TMPDIR:-/tmp}/artagon-code-proof-eval.XXXXXX")"
# shellcheck disable=SC2329 # Invoked indirectly via EXIT trap.
cleanup()
{
  rm -rf -- "${TMP_WORK}"
}
trap cleanup EXIT

fail()
{
  printf 'FAIL: %s\n' "${1}" >&2
  exit 1
}

pass()
{
  printf 'PASS: %s\n' "${1}"
}

# 1. Verify strict clean-room SPDX MIT license across all 4 M2b manifests & LICENSE.
jq -s -e '
  length == 4
  and all(.license == "MIT")
  and all(.name == "artagon-code-proof")
  and (.[2] | (has("skills") or has("hooks") or has("agents")) | not)
  and (.[2].displayName == .[1].interface.displayName)
' \
  "${PLUGIN_DIR}/.claude-plugin/plugin.json" \
  "${PLUGIN_DIR}/.codex-plugin/plugin.json" \
  "${PLUGIN_DIR}/.antigravity-plugin/plugin.json" \
  "${PLUGIN_DIR}/.github/plugin/plugin.json" >/dev/null \
  || fail "M2b 4-manifest SPDX MIT parity check failed"
[[ -f "${PLUGIN_DIR}/LICENSE" ]] && [[ ! -L "${PLUGIN_DIR}/LICENSE" ]] || fail "MIT LICENSE missing or symlink"
grep -Fq 'MIT License' "${PLUGIN_DIR}/LICENSE" || fail "LICENSE is not MIT"
pass "clean-room SPDX MIT 4-manifest parity and LICENSE verified"

# 2. Verify zero copied upstream Meta scripts or non-ML-training rider boilerplate inside plugin.
found_upstream="$(find "${PLUGIN_DIR}" -name 'preflight.sh' -o -name 'PINS.toml' -o -name 'csyntax2sexp*')"
if [[ -n "${found_upstream}" ]]
then
  fail "forbidden upstream Meta artifact found inside plugins/artagon-code-proof: ${found_upstream}"
fi
if grep -Riq 'not intended for use to train, fine-tune, distill' "${PLUGIN_DIR}"
then
  fail "upstream non-ML-training rider text found copied inside plugins/artagon-code-proof"
fi
pass "zero copied upstream Meta files or rider text inside plugins/artagon-code-proof"

# 3. Verify code-proof-doctor.sh --help and --json (mutations=none, zero writes).
"${DOCTOR_SH}" --help >/dev/null || fail "code-proof-doctor.sh --help exited non-zero"
pass "code-proof-doctor.sh --help"

mkdir -p "${TMP_WORK}/doctor-cwd"
doc_json="$(cd "${TMP_WORK}/doctor-cwd" && "${DOCTOR_SH}" --json)"
jq -e '
  .doctor == "code-proof-doctor"
  and .license == "MIT"
  and .mutations == "none"
  and .invoked_upstream_preflight == false
  and .restricted_boundary.plugin_clean_room_mit == true
  and (.platform | has("os") and has("arch") and has("cert_lane_supported"))
' <<<"${doc_json}" >/dev/null || fail "code-proof-doctor.sh --json missing required fields: ${doc_json}"
cwd_entries="$(ls -A "${TMP_WORK}/doctor-cwd")"
if [[ -n "${cwd_entries}" ]]
then
  fail "code-proof-doctor.sh wrote unexpected files into cwd"
fi
pass "code-proof-doctor.sh --json passive read-only contract"

# 4. Trap test: synthetic checkout with a lethal trap `preflight.sh` MUST NEVER be executed!
TRAP_CO="${TMP_WORK}/trap-checkout"
TRAP_SENTINEL="${TMP_WORK}/preflight-was-executed"
mkdir -p "${TRAP_CO}/skills/code-proof/scripts"
printf 'lean = "v4.35.0"\n' >"${TRAP_CO}/PINS.toml"
printf 'Apache-2.0 with rider\n' >"${TRAP_CO}/LICENSE"
printf '# Ledger\n' >"${TRAP_CO}/LEDGER.md"
cat >"${TRAP_CO}/skills/code-proof/scripts/preflight.sh" <<EOF
#!/bin/bash
printf 'MUTATED\n' >"${TRAP_SENTINEL}"
exit 99
EOF
chmod 0755 "${TRAP_CO}/skills/code-proof/scripts/preflight.sh"

co_json="$(cd "${TMP_WORK}/doctor-cwd" && "${DOCTOR_SH}" --checkout "${TRAP_CO}" --json)"
if [[ -e "${TRAP_SENTINEL}" ]]
then
  fail "CRITICAL: code-proof-doctor.sh executed upstream preflight.sh!"
fi
jq -e '
  .mutations == "none"
  and .invoked_upstream_preflight == false
  and .checkout.provided == true
  and .checkout.has_pins_toml == true
  and .checkout.has_license == true
  and .checkout.has_ledger_md == true
  and .checkout.has_upstream_preflight_sh == true
' <<<"${co_json}" >/dev/null || fail "checkout metadata probe mismatch: ${co_json}"
cwd_entries="$(ls -A "${TMP_WORK}/doctor-cwd")"
if [[ -n "${cwd_entries}" ]]
then
  fail "code-proof-doctor.sh --checkout wrote unexpected files into cwd"
fi
pass "negative control passed: trap upstream preflight.sh was detected passively and NEVER executed"

printf 'ALL artagon-code-proof checks passed (bash %s)\n' "${BASH_VERSION}"
