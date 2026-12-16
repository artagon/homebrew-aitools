#!/bin/bash
# run-negative-controls.sh [--live] — Bash 3.2/5+ test suite for artagon-tlaplus.
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd -P)"
REPO_ROOT="$(cd "${SCRIPT_DIR}/../../.." && pwd -P)"
DOCTOR_SH="${REPO_ROOT}/plugins/artagon-tlaplus/skills/tla-setup/scripts/tla-doctor.sh"
FLIP_SH="${REPO_ROOT}/plugins/artagon-tlaplus/skills/tla-check/scripts/tla-flip-check.sh"
AST_GREP_RUNNER="${REPO_ROOT}/tests/plugin-evals/run-ast-grep-tests.sh"
RULES_DIR="${REPO_ROOT}/plugins/artagon-tlaplus/skills/tla-check/assets/ast-grep-rules"
TESTS_DIR="${REPO_ROOT}/plugins/artagon-tlaplus/skills/tla-check/assets/ast-grep-tests"
FIXTURES_DIR="${SCRIPT_DIR}/fixtures"

LIVE_MODE=0
if [[ "${1:-}" == "--live" ]]
then
  LIVE_MODE=1
fi

TMP_WORK="$(mktemp -d "${TMPDIR:-/tmp}/artagon-tlaplus-eval.XXXXXX")"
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

# 1. Verify tla-doctor.sh --help and --json (mutations=none, zero writes, all required keys).
"${DOCTOR_SH}" --help >/dev/null || fail "tla-doctor.sh --help exited non-zero"
pass "tla-doctor.sh --help"

mkdir -p "${TMP_WORK}/doctor-cwd"
doc_json="$(cd "${TMP_WORK}/doctor-cwd" && "${DOCTOR_SH}" --json)"
jq -e '
  .doctor == "tla-doctor"
  and .mutations == "none"
  and (.native | has("manyan") and has("tla") and has("tla_mcp") and has("tlx") and has("tlauc"))
  and (.jvm_and_proof | has("tlc") and has("tlasany") and has("apalache_mc") and has("tlapm") and has("tlapm_mcp"))
  and (.quint | has("present") and has("apalache_dist_path"))
  and (.telemetry | has("esc_txt_exists") and has("esc_txt_no_statistics"))
' <<<"${doc_json}" >/dev/null || fail "tla-doctor.sh --json missing required fields: ${doc_json}"
cwd_entries="$(ls -A "${TMP_WORK}/doctor-cwd")"
if [[ -n "${cwd_entries}" ]]
then
  fail "tla-doctor.sh wrote unexpected files into cwd"
fi
pass "tla-doctor.sh --json passive read-only contract"

# 2. Build hermetic mock TLC binary that inspects the spec content cleanly.
MOCK_TLC="${TMP_WORK}/mock-tlc"
cat >"${MOCK_TLC}" <<'EOF'
#!/bin/bash
set -euo pipefail
spec=""
for arg in "$@"
do
  spec="${arg}"
done

if grep -Fq 'x === 0' "${spec}"
then
  printf '***Parse Error***\n'
  printf 'Error: Parsing or semantic analysis failed.\n'
  exit 150
fi

if grep -Fq 'x \in {}' "${spec}"
then
  printf 'Computing initial states...\n'
  printf 'Finished computing initial states: 0 distinct states generated.\n'
  printf 'Model checking completed. No error has been found.\n'
  exit 0
fi

if grep -Fq "Next == x' = x + 1" "${spec}"
then
  printf 'Computing initial states...\n'
  printf 'Finished computing initial states: 1 distinct state generated.\n'
  if [[ "${MOCK_WRONG_INV:-0}" == "1" ]]
  then
    printf 'Error: Invariant OtherInv is violated.\n'
  else
    printf 'Error: Invariant Inv is violated.\n'
  fi
  if [[ "${MOCK_OMIT_TRACE:-0}" != "1" ]]
  then
    printf 'Error: The behavior up to this point is:\n'
    printf 'State 1: <Initial predicate>\nx = 0\nState 2:\nx = 3\n'
  fi
  exit 12
fi

printf 'Computing initial states...\n'
printf 'Finished computing initial states: 1 distinct state generated.\n'
printf 'Model checking completed. No error has been found.\n'
exit 0
EOF
chmod 0755 "${MOCK_TLC}"

# 3. Positive control: Counter.tla + ViolationMutant.tla passes flip check with isolated cleanup.
mkdir -p "${TMP_WORK}/flip-cwd"
pos_out="$(cd "${TMP_WORK}/flip-cwd" && "${FLIP_SH}" \
  --checker tlc \
  --checker-bin "${MOCK_TLC}" \
  --spec "${FIXTURES_DIR}/Counter.tla" \
  --cfg "${FIXTURES_DIR}/Counter.cfg" \
  --mutant "${FIXTURES_DIR}/ViolationMutant.tla" \
  --invariant Inv \
  --json)"
jq -e '
  .verdict == "pass"
  and .mutations == "none"
  and .baseline.status == "pass"
  and .baseline.initial_states >= 1
  and .mutant.status == "pass"
  and .mutant.named_violation == true
  and .mutant.counterexample_trace == true
' <<<"${pos_out}" >/dev/null || fail "positive flip-check failed: ${pos_out}"
flip_entries="$(ls -A "${TMP_WORK}/flip-cwd")"
if [[ -n "${flip_entries}" ]]
then
  fail "tla-flip-check.sh leaked files into caller cwd"
fi
pass "Counter.tla + ViolationMutant.tla passes flip check with zero workspace mutations"

# 4. Negative control: empty Init (0 initial states) MUST fail.
empty_out=""
empty_rc=0
empty_out="$("${FLIP_SH}" \
  --checker tlc \
  --checker-bin "${MOCK_TLC}" \
  --spec "${FIXTURES_DIR}/EmptyInit.tla" \
  --cfg "${FIXTURES_DIR}/EmptyInit.cfg" \
  --mutant "${FIXTURES_DIR}/ViolationMutant.tla" \
  --invariant Inv \
  --json 2>&1)" || empty_rc=$?
if ((empty_rc == 0))
then
  fail "EmptyInit.tla unexpectedly passed"
fi
jq -e '.verdict == "fail" and .baseline.status == "fail" and ([.failures[] | startswith("empty_init:")] | any)' \
  <<<"${empty_out}" >/dev/null || fail "EmptyInit missing empty_init failure: ${empty_out}"
pass "negative control rejected: empty Init (0 initial states)"

# 5. Negative control: syntax error in mutant MUST fail (never miscounted as invariant violation).
syn_out=""
syn_rc=0
syn_out="$("${FLIP_SH}" \
  --checker tlc \
  --checker-bin "${MOCK_TLC}" \
  --spec "${FIXTURES_DIR}/Counter.tla" \
  --cfg "${FIXTURES_DIR}/Counter.cfg" \
  --mutant "${FIXTURES_DIR}/SyntaxErr.tla" \
  --invariant Inv \
  --json 2>&1)" || syn_rc=$?
if ((syn_rc == 0))
then
  fail "SyntaxErr.tla mutant unexpectedly passed"
fi
jq -e '.verdict == "fail" and .mutant.status == "fail" and ([.failures[] | startswith("mutant_parse_error:")] | any)' \
  <<<"${syn_out}" >/dev/null || fail "SyntaxErr missing mutant_parse_error failure: ${syn_out}"
pass "negative control rejected: syntax error mutant"

# 6. Negative control: tautology mutant (passes checker) MUST fail.
taut_out=""
taut_rc=0
taut_out="$("${FLIP_SH}" \
  --checker tlc \
  --checker-bin "${MOCK_TLC}" \
  --spec "${FIXTURES_DIR}/Counter.tla" \
  --cfg "${FIXTURES_DIR}/Counter.cfg" \
  --mutant "${FIXTURES_DIR}/TautologyMutant.tla" \
  --invariant Inv \
  --json 2>&1)" || taut_rc=$?
if ((taut_rc == 0))
then
  fail "TautologyMutant.tla unexpectedly passed"
fi
jq -e '.verdict == "fail" and .mutant.status == "fail" and ([.failures[] | startswith("tautology_mutant:")] | any)' \
  <<<"${taut_out}" >/dev/null || fail "TautologyMutant missing tautology_mutant failure: ${taut_out}"
pass "negative control rejected: tautology mutant"

# 7. Negative control: wrong invariant violated MUST fail.
wrong_out=""
wrong_rc=0
wrong_out="$(MOCK_WRONG_INV=1 "${FLIP_SH}" \
  --checker tlc \
  --checker-bin "${MOCK_TLC}" \
  --spec "${FIXTURES_DIR}/Counter.tla" \
  --cfg "${FIXTURES_DIR}/Counter.cfg" \
  --mutant "${FIXTURES_DIR}/ViolationMutant.tla" \
  --invariant Inv \
  --json 2>&1)" || wrong_rc=$?
if ((wrong_rc == 0))
then
  fail "wrong invariant violation unexpectedly passed"
fi
jq -e '.verdict == "fail" and .mutant.named_violation == false' <<<"${wrong_out}" >/dev/null ||
  fail "wrong invariant check missing named_violation=false: ${wrong_out}"
pass "negative control rejected: wrong invariant violated"

# 8. Negative control: missing counterexample trace MUST fail.
notrace_out=""
notrace_rc=0
notrace_out="$(MOCK_OMIT_TRACE=1 "${FLIP_SH}" \
  --checker tlc \
  --checker-bin "${MOCK_TLC}" \
  --spec "${FIXTURES_DIR}/Counter.tla" \
  --cfg "${FIXTURES_DIR}/Counter.cfg" \
  --mutant "${FIXTURES_DIR}/ViolationMutant.tla" \
  --invariant Inv \
  --json 2>&1)" || notrace_rc=$?
if ((notrace_rc == 0))
then
  fail "missing counterexample trace unexpectedly passed"
fi
jq -e '.verdict == "fail" and .mutant.counterexample_trace == false' <<<"${notrace_out}" >/dev/null ||
  fail "missing trace check missing counterexample_trace=false: ${notrace_out}"
pass "negative control rejected: missing counterexample trace"

# 9. Structural ast-grep rule-pack tests for TLA+, .cfg (tlapluscfg), and Quint.
"${AST_GREP_RUNNER}" \
  --rules-dir "${RULES_DIR}" \
  --tests-dir "${TESTS_DIR}" \
  --languages "tlaplus,tlapluscfg,quint" \
  --scan-clean "${FIXTURES_DIR}/Counter.tla" \
  --scan-clean "${FIXTURES_DIR}/Counter.cfg" \
  --scan-dirty "${FIXTURES_DIR}/TautologyMutant.tla" ||
  fail "tlaplus/tlapluscfg/quint ast-grep structural rule-test runner failed"

# 10. Optional live check against host tlc when --live is requested.
if ((LIVE_MODE == 1)) && command -v tlc >/dev/null 2>&1
then
  live_pos="$("${FLIP_SH}" \
    --checker tlc \
    --spec "${FIXTURES_DIR}/Counter.tla" \
    --cfg "${FIXTURES_DIR}/Counter.cfg" \
    --mutant "${FIXTURES_DIR}/ViolationMutant.tla" \
    --invariant Inv \
    --json)"
  jq -e '.verdict == "pass" and .baseline.initial_states >= 1 and .mutant.named_violation == true and .mutant.counterexample_trace == true' \
    <<<"${live_pos}" >/dev/null || fail "live tlc positive flip-check failed: ${live_pos}"

  live_empty_rc=0
  "${FLIP_SH}" --checker tlc --spec "${FIXTURES_DIR}/EmptyInit.tla" --cfg "${FIXTURES_DIR}/EmptyInit.cfg" \
    --mutant "${FIXTURES_DIR}/ViolationMutant.tla" --invariant Inv --json >/dev/null 2>&1 || live_empty_rc=$?
  ((live_empty_rc != 0)) || fail "live tlc EmptyInit unexpectedly passed"

  live_syn_rc=0
  "${FLIP_SH}" --checker tlc --spec "${FIXTURES_DIR}/Counter.tla" --cfg "${FIXTURES_DIR}/Counter.cfg" \
    --mutant "${FIXTURES_DIR}/SyntaxErr.tla" --invariant Inv --json >/dev/null 2>&1 || live_syn_rc=$?
  ((live_syn_rc != 0)) || fail "live tlc SyntaxErr unexpectedly passed"

  live_taut_rc=0
  "${FLIP_SH}" --checker tlc --spec "${FIXTURES_DIR}/Counter.tla" --cfg "${FIXTURES_DIR}/Counter.cfg" \
    --mutant "${FIXTURES_DIR}/TautologyMutant.tla" --invariant Inv --json >/dev/null 2>&1 || live_taut_rc=$?
  ((live_taut_rc != 0)) || fail "live tlc TautologyMutant unexpectedly passed"

  pass "live host tlc positive and all 3 negative controls passed"
fi

printf 'ALL artagon-tlaplus checks passed (bash %s)\n' "${BASH_VERSION}"
