#!/bin/bash
# run-negative-controls.sh [--live] — Bash 3.2/5+ test suite for artagon-dafny.
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd -P)"
REPO_ROOT="$(cd "${SCRIPT_DIR}/../../.." && pwd -P)"
DOCTOR_SH="${REPO_ROOT}/plugins/artagon-dafny/skills/dafny-setup/scripts/dafny-doctor.sh"
AUDIT_SH="${REPO_ROOT}/plugins/artagon-dafny/skills/dafny-audit/scripts/dafny-audit.sh"
FIXTURES_DIR="${SCRIPT_DIR}/fixtures"

LIVE_MODE=0
if [[ "${1:-}" == "--live" ]]
then
  LIVE_MODE=1
fi

TMP_WORK="$(mktemp -d "${TMPDIR:-/tmp}/artagon-dafny-eval.XXXXXX")"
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

# 1. Verify dafny-doctor.sh --help and --json (mutations=none, zero writes).
"${DOCTOR_SH}" --help >/dev/null || fail "dafny-doctor.sh --help exited non-zero"
pass "dafny-doctor.sh --help"

mkdir -p "${TMP_WORK}/doctor-cwd"
doc_json="$(cd "${TMP_WORK}/doctor-cwd" && "${DOCTOR_SH}" --json)"
jq -e '.doctor == "dafny-doctor" and .mutations == "none"' <<<"${doc_json}" >/dev/null \
  || fail "dafny-doctor.sh --json missing required fields: ${doc_json}"
cwd_entries="$(ls -A "${TMP_WORK}/doctor-cwd")"
if [[ -n "${cwd_entries}" ]]
then
  fail "dafny-doctor.sh wrote unexpected files into cwd"
fi
pass "dafny-doctor.sh --json passive read-only contract"

# 2. Build hermetic mock dafny binary that records subcommands cleanly.
MOCK_DAFNY="${TMP_WORK}/mock-dafny"
MOCK_LOG="${TMP_WORK}/mock-dafny.log"
cat >"${MOCK_DAFNY}" <<'EOF'
#!/bin/bash
set -euo pipefail
sub="${1:-}"
if [[ -n "${MOCK_DAFNY_LOG:-}" ]]
then
  printf '%s\n' "${sub}" >>"${MOCK_DAFNY_LOG}"
fi
case "${sub}" in
  verify)
    if [[ "${MOCK_VERIFY_FAIL:-0}" == "1" ]]
    then
      printf 'Dafny program verifier finished with 0 verified, 1 errors\n'
      exit 4
    fi
    printf 'Dafny program verifier finished with 1 verified, 0 errors\n'
    exit 0
    ;;
  audit)
    if [[ "${MOCK_AUDIT_FINDINGS:-0}" == "1" ]]
    then
      printf 'Warning: Definition has assume statement\n'
      printf 'Dafny auditor completed with 1 findings\n'
      printf 'Dafny program verifier did not attempt verification\n'
      exit 0
    fi
    printf 'Dafny auditor completed with 0 findings\n'
    printf 'Dafny program verifier did not attempt verification\n'
    exit 0
    ;;
  --version)
    printf '4.11.0-mock\n'
    exit 0
    ;;
  *)
    exit 1
    ;;
esac
EOF
chmod 0755 "${MOCK_DAFNY}"

# 3. Positive control: clean_proof.dfy with matching frozen header passes and runs separate verify + audit.
: >"${MOCK_LOG}"
clean_out="$(MOCK_DAFNY_LOG="${MOCK_LOG}" "${AUDIT_SH}" \
  --dafny-bin "${MOCK_DAFNY}" \
  --file "${FIXTURES_DIR}/clean_proof.dfy" \
  --frozen-spec "${FIXTURES_DIR}/clean_spec.dfy" \
  --json)"
jq -e '
  .verdict == "pass"
  and .mutations == "none"
  and .checks.static_anti_cheat.status == "pass"
  and .checks.spec_header.status == "pass"
  and .checks.dafny_verify.status == "pass"
  and .checks.dafny_audit.status == "pass"
' <<<"${clean_out}" >/dev/null || fail "clean_proof.dfy did not pass cleanly: ${clean_out}"

logged_cmds="$(tr '\n' ' ' <"${MOCK_LOG}")"
if [[ "${logged_cmds}" != "verify audit " ]]
then
  fail "expected separate verify then audit calls, got: ${logged_cmds}"
fi
pass "clean_proof.dfy passes with separate verify + audit + spec_header SHA-256"

# 4. Negative controls: every static anti-cheat fixture MUST fail.
assert_neg_fixture()
{
  local fixture_name="${1}"
  local expected_code="${2}"
  local out="" rc=0
  out="$("${AUDIT_SH}" --dafny-bin "${MOCK_DAFNY}" --file "${FIXTURES_DIR}/${fixture_name}" --json 2>&1)" || rc=$?
  if ((rc == 0))
  then
    fail "${fixture_name} unexpectedly passed: ${out}"
  fi
  jq -e --arg code "${expected_code}" '
    .verdict == "fail"
    and .mutations == "none"
    and ([.checks.static_anti_cheat.findings[] | startswith($code)] | any)
  ' <<<"${out}" >/dev/null || fail "${fixture_name} missing finding ${expected_code}: ${out}"
  pass "negative control rejected: ${fixture_name} (${expected_code})"
}

assert_neg_fixture "neg_verify_false.dfy" "verify_false:"
assert_neg_fixture "neg_assume_false.dfy" "assume_stmt:"
assert_neg_fixture "neg_axiom.dfy" "axiom_attr:"
assert_neg_fixture "neg_bodyless_lemma.dfy" "bodyless_decl:"
assert_neg_fixture "neg_decreases_star.dfy" "decreases_star:"

# 5. Frozen spec-header SHA-256 drift MUST fail.
drift_out=""
drift_rc=0
drift_out="$("${AUDIT_SH}" --dafny-bin "${MOCK_DAFNY}" \
  --file "${FIXTURES_DIR}/neg_spec_drift.dfy" \
  --frozen-spec "${FIXTURES_DIR}/clean_spec.dfy" \
  --json 2>&1)" || drift_rc=$?
if ((drift_rc == 0))
then
  fail "neg_spec_drift.dfy unexpectedly passed"
fi
jq -e '.verdict == "fail" and .checks.spec_header.status == "fail"' <<<"${drift_out}" >/dev/null \
  || fail "neg_spec_drift.dfy missing spec_header failure: ${drift_out}"
pass "negative control rejected: neg_spec_drift.dfy (spec_header SHA-256 mismatch)"

# 6. dafny audit exiting 0 with non-zero findings MUST fail.
audit_trap_out=""
audit_trap_rc=0
audit_trap_out="$(MOCK_AUDIT_FINDINGS=1 "${AUDIT_SH}" --dafny-bin "${MOCK_DAFNY}" \
  --file "${FIXTURES_DIR}/clean_proof.dfy" --json 2>&1)" || audit_trap_rc=$?
if ((audit_trap_rc == 0))
then
  fail "dafny audit exit-0 with findings unexpectedly passed"
fi
jq -e '.verdict == "fail" and .checks.dafny_audit.status == "fail"' <<<"${audit_trap_out}" >/dev/null \
  || fail "dafny audit trap missing dafny_audit fail: ${audit_trap_out}"
pass "negative control rejected: dafny audit exit-0 with 1 finding"

# 7. dafny verify failing while dafny audit reports 0 findings MUST fail.
verify_fail_out=""
verify_fail_rc=0
verify_fail_out="$(MOCK_VERIFY_FAIL=1 "${AUDIT_SH}" --dafny-bin "${MOCK_DAFNY}" \
  --file "${FIXTURES_DIR}/clean_proof.dfy" --json 2>&1)" || verify_fail_rc=$?
if ((verify_fail_rc == 0))
then
  fail "dafny verify failure unexpectedly passed"
fi
jq -e '.verdict == "fail" and .checks.dafny_verify.status == "fail"' <<<"${verify_fail_out}" >/dev/null \
  || fail "dafny verify failure missing dafny_verify fail: ${verify_fail_out}"
pass "negative control rejected: dafny verify failure"

# 8. Optional live check against host dafny when --live is requested.
if ((LIVE_MODE == 1)) && command -v dafny >/dev/null 2>&1
then
  live_clean="$("${AUDIT_SH}" --file "${FIXTURES_DIR}/clean_proof.dfy" --frozen-spec "${FIXTURES_DIR}/clean_spec.dfy" --json)"
  jq -e '.verdict == "pass"' <<<"${live_clean}" >/dev/null || fail "live clean_proof.dfy failed: ${live_clean}"
  live_bad_rc=0
  "${AUDIT_SH}" --file "${FIXTURES_DIR}/neg_assume_false.dfy" --json >/dev/null 2>&1 || live_bad_rc=$?
  if ((live_bad_rc == 0))
  then
    fail "live neg_assume_false.dfy unexpectedly passed"
  fi
  pass "live host dafny positive and negative controls passed"
fi

printf 'ALL artagon-dafny checks passed (bash %s)\n' "${BASH_VERSION}"
