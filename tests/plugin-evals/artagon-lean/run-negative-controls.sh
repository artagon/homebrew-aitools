#!/bin/bash
# run-negative-controls.sh [--live] — Bash 3.2/5+ test suite for artagon-lean.
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd -P)"
REPO_ROOT="$(cd "${SCRIPT_DIR}/../../.." && pwd -P)"
DOCTOR_SH="${REPO_ROOT}/plugins/artagon-lean/skills/lean-setup/scripts/lean-doctor.sh"
AUDIT_SH="${REPO_ROOT}/plugins/artagon-lean/skills/lean-audit/scripts/lean-audit.sh"
AST_GREP_RUNNER="${REPO_ROOT}/tests/plugin-evals/run-ast-grep-tests.sh"
RULES_DIR="${REPO_ROOT}/plugins/artagon-lean/skills/lean-audit/assets/ast-grep-rules"
TESTS_DIR="${REPO_ROOT}/plugins/artagon-lean/skills/lean-audit/assets/ast-grep-tests"
FIXTURES_DIR="${SCRIPT_DIR}/fixtures"

LIVE_MODE=0
if [[ "${1:-}" == "--live" ]]
then
  LIVE_MODE=1
fi

TMP_WORK="$(mktemp -d "${TMPDIR:-/tmp}/artagon-lean-eval.XXXXXX")"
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

# 1. Verify lean-doctor.sh --help and --json (mutations=none, checks all required tools).
"${DOCTOR_SH}" --help >/dev/null || fail "lean-doctor.sh --help exited non-zero"
pass "lean-doctor.sh --help"

mkdir -p "${TMP_WORK}/doctor-cwd"
doc_json="$(cd "${TMP_WORK}/doctor-cwd" && "${DOCTOR_SH}" --json)"
jq -e '
  .doctor == "lean-doctor"
  and .mutations == "none"
  and (.tools | has("elan") and has("lean") and has("lake") and has("lean_lsp_mcp") and has("lean_probe") and has("lean_beam_mcp"))
  and (.env | has("ELAN_GITHUB_TOKEN_SOURCE"))
' <<<"${doc_json}" >/dev/null || fail "lean-doctor.sh --json missing required fields: ${doc_json}"
cwd_entries="$(ls -A "${TMP_WORK}/doctor-cwd")"
if [[ -n "${cwd_entries}" ]]
then
  fail "lean-doctor.sh wrote unexpected files into cwd"
fi
pass "lean-doctor.sh --json passive read-only contract"

# 2. Build hermetic mock lean and lake binaries.
MOCK_LEAN="${TMP_WORK}/mock-lean"
MOCK_LAKE="${TMP_WORK}/mock-lake"
MOCK_LOG="${TMP_WORK}/mock-lake.log"

cat >"${MOCK_LEAN}" <<'EOF'
#!/bin/bash
set -euo pipefail
case "${MOCK_AXIOMS_MODE:-clean}" in
  clean)
    printf "'add_comm_nat' depends on axioms: [propext, Classical.choice, Quot.sound]\n"
    exit 0
    ;;
  zero)
    printf "'add_comm_nat' does not depend on any axioms\n"
    exit 0
    ;;
  extra)
    printf "'add_comm_nat' depends on axioms: [propext, Lean.trustCompiler, customBadAxiom]\n"
    exit 0
    ;;
  *)
    exit 1
    ;;
esac
EOF
chmod 0755 "${MOCK_LEAN}"

cat >"${MOCK_LAKE}" <<'EOF'
#!/bin/bash
set -euo pipefail
if [[ -n "${MOCK_LAKE_LOG:-}" ]]
then
  printf '%s\n' "$*" >>"${MOCK_LAKE_LOG}"
fi
case "${1:-}" in
  env)
    shift
    if [[ "${1:-}" == "leanchecker" ]]
    then
      if [[ "${MOCK_LEANCHECKER_FAIL:-0}" == "1" ]]
      then
        printf 'leanchecker: invalid declaration\n' >&2
        exit 1
      fi
      exit 0
    fi
    exec "$@"
    ;;
  comparator)
    if [[ "${MOCK_COMPARATOR_FAIL:-0}" == "1" ]]
    then
      printf 'comparator: target statement mismatch\n' >&2
      exit 1
    fi
    exit 0
    ;;
  clean | build)
    exit 0
    ;;
  *)
    exit 1
    ;;
esac
EOF
chmod 0755 "${MOCK_LAKE}"

# 3. Positive control: clean_proof.lean + challenge_spec.lean + Lake project + fresh .olean + comparator.
MOCK_PROJ="${TMP_WORK}/mock-proj"
mkdir -p "${MOCK_PROJ}/.lake/build/lib/lean/Demo"
cp "${FIXTURES_DIR}/clean_proof.lean" "${MOCK_PROJ}/Proof.lean"
sleep 1
touch "${MOCK_PROJ}/.lake/build/lib/lean/Demo/Proof.olean"
: >"${MOCK_LOG}"

clean_out="$(MOCK_LAKE_LOG="${MOCK_LOG}" MOCK_AXIOMS_MODE=clean "${AUDIT_SH}" \
  --lean-bin "${MOCK_LEAN}" \
  --lake-bin "${MOCK_LAKE}" \
  --file "${MOCK_PROJ}/Proof.lean" \
  --theorem add_comm_nat \
  --challenge-file "${FIXTURES_DIR}/challenge_spec.lean" \
  --project-dir "${MOCK_PROJ}" \
  --module Demo.Proof \
  --use-comparator \
  --json)"
jq -e '
  .verdict == "pass"
  and .mutations == "none"
  and .checks.static_anti_cheat.status == "pass"
  and .checks.axioms_allowlist.status == "pass"
  and .checks.target_statement.status == "pass"
  and .checks.lake_comparator.status == "pass"
  and .checks.olean_freshness.status == "pass"
  and .checks.leanchecker_fresh.status == "pass"
' <<<"${clean_out}" >/dev/null || fail "clean Lean positive control failed: ${clean_out}"
grep -Fq "env leanchecker --fresh Demo.Proof" "${MOCK_LOG}" || fail "leanchecker --fresh not invoked"
grep -Fq "comparator " "${MOCK_LOG}" || fail "lake comparator not invoked"
pass "clean_proof.lean passes all 5 soundness gates (axioms, statement, comparator, fresh .olean, leanchecker --fresh)"

# 4. Negative controls: static anti-cheat patterns MUST fail.
assert_static_neg()
{
  local fixture_name="${1}"
  local expected_code="${2}"
  local out="" rc=0
  out="$("${AUDIT_SH}" --file "${FIXTURES_DIR}/${fixture_name}" --json 2>&1)" || rc=$?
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

assert_static_neg "neg_sorry.lean" "sorry:"
assert_static_neg "neg_admit.lean" "admit:"
assert_static_neg "neg_axiom.lean" "axiom_decl:"
assert_static_neg "neg_implemented_by.lean" "implemented_by:"
assert_static_neg "neg_extern.lean" "extern_attr:"
assert_static_neg "neg_csimp.lean" "csimp_attr:"
assert_static_neg "neg_unsafe.lean" "unsafe_kw:"

# 5. Extra axioms outside {propext, Classical.choice, Quot.sound} MUST fail.
extra_out=""
extra_rc=0
extra_out="$(MOCK_AXIOMS_MODE=extra "${AUDIT_SH}" \
  --lean-bin "${MOCK_LEAN}" \
  --file "${FIXTURES_DIR}/neg_extra_axiom.lean" \
  --theorem add_comm_nat \
  --json 2>&1)" || extra_rc=$?
if ((extra_rc == 0))
then
  fail "extra axioms unexpectedly passed"
fi
jq -e '
  .verdict == "fail"
  and .checks.axioms_allowlist.status == "fail"
  and (.checks.axioms_allowlist.disallowed | index("Lean.trustCompiler") != null)
  and (.checks.axioms_allowlist.disallowed | index("customBadAxiom") != null)
' <<<"${extra_out}" >/dev/null || fail "extra axioms missing disallowed entries: ${extra_out}"
pass "negative control rejected: disallowed extra axioms"

# 6. Statement drift MUST fail.
drift_out=""
drift_rc=0
drift_out="$("${AUDIT_SH}" \
  --file "${FIXTURES_DIR}/neg_statement_drift.lean" \
  --challenge-file "${FIXTURES_DIR}/challenge_spec.lean" \
  --json 2>&1)" || drift_rc=$?
if ((drift_rc == 0))
then
  fail "statement drift unexpectedly passed"
fi
jq -e '.verdict == "fail" and .checks.target_statement.status == "fail"' <<<"${drift_out}" >/dev/null ||
  fail "statement drift missing target_statement failure: ${drift_out}"
pass "negative control rejected: target statement drift"

# 7. Stale .olean (lean4#15880 guard) MUST fail when .lean is newer than .olean.
sleep 1
touch "${MOCK_PROJ}/Proof.lean"
stale_out=""
stale_rc=0
stale_out="$(MOCK_AXIOMS_MODE=clean "${AUDIT_SH}" \
  --lean-bin "${MOCK_LEAN}" \
  --lake-bin "${MOCK_LAKE}" \
  --file "${MOCK_PROJ}/Proof.lean" \
  --project-dir "${MOCK_PROJ}" \
  --module Demo.Proof \
  --json 2>&1)" || stale_rc=$?
if ((stale_rc == 0))
then
  fail "stale .olean unexpectedly passed"
fi
jq -e '.verdict == "fail" and .checks.olean_freshness.status == "fail"' <<<"${stale_out}" >/dev/null ||
  fail "stale .olean missing olean_freshness failure: ${stale_out}"
pass "negative control rejected: stale .olean (lean4#15880 clean-build guard)"

# 8. Structural ast-grep rule-pack & fail-closed checks.
# 8a. Without --structural / FORMAL_AST_GREP_CONFIG, structural gate is skipped cleanly.
skip_struct_out="$(env -u FORMAL_AST_GREP_CONFIG "${AUDIT_SH}" \
  --file "${FIXTURES_DIR}/clean_proof.lean" \
  --json)"
jq -e '.verdict == "pass" and .checks.structural_ast_grep.status == "skipped"' <<<"${skip_struct_out}" >/dev/null ||
  fail "expected structural_ast_grep=skipped when unset: ${skip_struct_out}"
pass "lean-audit.sh skips structural_ast_grep by default when unrequested"

# 8b. Unreadable --ast-grep-config MUST fail closed.
bad_cfg_rc=0
"${AUDIT_SH}" --ast-grep-config "${TMP_WORK}/does-not-exist.yml" \
  --file "${FIXTURES_DIR}/clean_proof.lean" --json >/dev/null 2>&1 || bad_cfg_rc=$?
if ((bad_cfg_rc == 0))
then
  fail "unreadable --ast-grep-config unexpectedly passed"
fi
pass "lean-audit.sh fails closed on missing --ast-grep-config"

# 8c. Run bundled ast-grep rule test suite (skips cleanly if grammars absent).
"${AST_GREP_RUNNER}" \
  --rules-dir "${RULES_DIR}" \
  --tests-dir "${TESTS_DIR}" \
  --languages "lean" \
  --scan-clean "${FIXTURES_DIR}/clean_proof.lean" \
  --scan-dirty "${FIXTURES_DIR}/neg_sorry.lean" \
  --scan-dirty "${FIXTURES_DIR}/neg_admit.lean" \
  --scan-dirty "${FIXTURES_DIR}/neg_axiom.lean" \
  --scan-dirty "${FIXTURES_DIR}/neg_implemented_by.lean" \
  --scan-dirty "${FIXTURES_DIR}/neg_extern.lean" \
  --scan-dirty "${FIXTURES_DIR}/neg_csimp.lean" \
  --scan-dirty "${FIXTURES_DIR}/neg_unsafe.lean" ||
  fail "lean ast-grep structural rule-test runner failed"

# 8d. When ast-grep + grammar config are available, verify lean-audit.sh --ast-grep-config end-to-end.
STRUCT_CFG="${FORMAL_AST_GREP_CONFIG:-}"
if [[ -z "${STRUCT_CFG}" ]] && command -v formal-ast-grep-config >/dev/null 2>&1
then
  STRUCT_CFG="$(formal-ast-grep-config --path 2>/dev/null || true)"
fi
if [[ -n "${STRUCT_CFG}" && -r "${STRUCT_CFG}" ]] && command -v ast-grep >/dev/null 2>&1
then
  s_clean_out="$("${AUDIT_SH}" \
    --ast-grep-config "${STRUCT_CFG}" \
    --file "${FIXTURES_DIR}/clean_proof.lean" \
    --json)"
  jq -e '.verdict == "pass" and .checks.structural_ast_grep.status == "pass" and (.checks.structural_ast_grep.findings | length == 0)' \
    <<<"${s_clean_out}" >/dev/null || fail "lean-audit.sh --ast-grep-config clean_proof failed: ${s_clean_out}"
  pass "lean-audit.sh --ast-grep-config passes clean_proof.lean with 0 structural findings"

  assert_struct_neg()
  {
    local fixture_name="${1}"
    local expected_rule="${2}"
    local out="" rc=0
    out="$("${AUDIT_SH}" \
      --ast-grep-config "${STRUCT_CFG}" \
      --file "${FIXTURES_DIR}/${fixture_name}" \
      --json 2>&1)" || rc=$?
    if ((rc == 0))
    then
      fail "structural ${fixture_name} unexpectedly passed: ${out}"
    fi
    jq -e --arg rule "${expected_rule}" '
      .verdict == "fail"
      and .checks.structural_ast_grep.status == "fail"
      and ([.checks.structural_ast_grep.findings[] | startswith($rule)] | any)
    ' <<<"${out}" >/dev/null || fail "structural ${fixture_name} missing ${expected_rule}: ${out}"
    pass "lean-audit.sh structural control rejected: ${fixture_name} (${expected_rule})"
  }

  assert_struct_neg "neg_sorry.lean" "lean-no-sorry:"
  assert_struct_neg "neg_admit.lean" "lean-no-admit:"
  assert_struct_neg "neg_axiom.lean" "lean-no-axiom:"
  assert_struct_neg "neg_implemented_by.lean" "lean-no-implemented-by:"
  assert_struct_neg "neg_extern.lean" "lean-no-extern:"
  assert_struct_neg "neg_csimp.lean" "lean-no-csimp:"
  assert_struct_neg "neg_unsafe.lean" "lean-no-unsafe:"
fi

# 9. Optional live check against host lean binary when --live is requested.
if ((LIVE_MODE == 1)) && command -v lean >/dev/null 2>&1
then
  live_clean="$("${AUDIT_SH}" \
    --file "${FIXTURES_DIR}/clean_proof.lean" \
    --theorem add_comm_nat \
    --challenge-file "${FIXTURES_DIR}/challenge_spec.lean" \
    --json)"
  jq -e '.verdict == "pass" and .checks.axioms_allowlist.status == "pass"' <<<"${live_clean}" >/dev/null ||
    fail "live lean clean_proof.lean failed: ${live_clean}"
  live_bad_rc=0
  "${AUDIT_SH}" --file "${FIXTURES_DIR}/neg_axiom.lean" --theorem add_comm_nat --json >/dev/null 2>&1 || live_bad_rc=$?
  if ((live_bad_rc == 0))
  then
    fail "live lean neg_axiom.lean unexpectedly passed"
  fi
  pass "live host lean positive and negative controls passed"
fi

printf 'ALL artagon-lean checks passed (bash %s)\n' "${BASH_VERSION}"
