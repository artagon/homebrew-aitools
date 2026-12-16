#!/bin/bash
# tla-flip-check.sh — isolated deterministic TLA+ mutation ("flip") soundness gate.
#
# Runs strictly inside an isolated mktemp -d cleaned up on EXIT ("mutations": "none"
# on the caller workspace) and enforces:
#   1. Baseline spec parses cleanly, exits 0, and generates >= 1 initial state.
#   2. Mutant spec parses cleanly (syntax/parse/semantic errors FAIL the gate and
#      are NEVER miscounted as invariant violations).
#   3. Mutant fails non-zero with an explicit violation naming `--invariant` AND
#      a concrete counterexample trace.
#
# Exit codes: 0 flip check passed; 1 flip check failed; 64 usage error;
# 69 no supported TLA+ checker found. Bash 3.2+ compatible.
# shellcheck disable=SC2310,SC2311,SC2312
set -euo pipefail

readonly EX_FAIL=1
readonly EX_USAGE=64
readonly EX_UNAVAILABLE=69

WORK_TMP=""
# shellcheck disable=SC2329 # Invoked indirectly via EXIT trap.
cleanup_tmp()
{
  if [[ -n "${WORK_TMP}" && -d "${WORK_TMP}" ]]
  then
    rm -rf -- "${WORK_TMP}"
  fi
}
trap cleanup_tmp EXIT

usage()
{
  cat <<'EOF'
Usage: tla-flip-check.sh --spec FILE --cfg FILE --mutant FILE --invariant NAME [OPTIONS]

Deterministic read-only TLA+ flip-check gate inside an isolated mktemp -d sandbox.
Verifies a non-vacuous passing baseline (>= 1 initial state) and confirms an
injected mutant triggers a named counterexample trace for --invariant (rejecting
parse/syntax errors and tautological mutants).

Options:
  --spec FILE          Baseline .tla specification (required)
  --cfg FILE           Baseline .cfg model configuration (required)
  --mutant FILE        Mutated .tla specification expected to violate --invariant (required)
  --mutant-cfg FILE    Optional .cfg for mutant (defaults to --cfg)
  --invariant NAME     Exact invariant name expected to be violated by --mutant (required)
  --checker KIND       Checker kind: auto|tlc|manyan|tlx|tla (default: auto)
  --checker-bin PATH   Explicit checker executable path
  --json               Emit machine-readable JSON report
  -h, --help           Show this help and exit 0

Exit codes:
  0   Baseline passed (>=1 initial state) and mutant violated named invariant with trace
  1   Flip check failed (empty Init, parse error, baseline failure, or tautology mutant)
  64  Usage error
  69  No TLA+ checker binary available
EOF
}

json_escape()
{
  local s="${1}"
  s="${s//\\/\\\\}"
  s="${s//\"/\\\"}"
  s="${s//$'\t'/\\t}"
  s="${s//$'\r'/\\r}"
  s="${s//$'\n'/\\n}"
  printf '%s' "${s}"
}

json_array()
{
  local first=1
  local item=""
  printf '['
  for item in "$@"
  do
    if ((first == 0))
    then
      printf ', '
    fi
    printf '"%s"' "$(json_escape "${item}")"
    first=0
  done
  printf ']'
}

extract_module_name()
{
  local spec_path="${1}"
  local mod=""
  mod="$(awk '
    /^[[:space:]]*-+[[:space:]]*MODULE[[:space:]]+[A-Za-z_][A-Za-z0-9_]*[[:space:]]*-+/ {
      line = $0
      sub(/^[[:space:]]*-+[[:space:]]*MODULE[[:space:]]+/, "", line)
      sub(/[[:space:]]*-+.*$/, "", line)
      print line
      exit
    }
  ' "${spec_path}")"
  if [[ -n "${mod}" ]]
  then
    printf '%s' "${mod}"
  else
    local base=""
    base="$(basename "${spec_path}" .tla)"
    printf '%s' "${base}"
  fi
}

has_parse_or_semantic_error()
{
  local out="${1}"
  grep -Eq '(\*\*\*Parse Error\*\*\*|Parsing or semantic analysis failed|AbortException|Fatal errors while parsing|Semantic errors|Could not parse module|cannot be a constant|[Pp]arse [Ee]rror|[Ss]yntax [Ee]rror)' <<<"${out}"
}

extract_initial_states()
{
  local out="${1}"
  awk '
    /Finished computing initial states:[[:space:]]*[0-9]+/ {
      s = $0
      sub(/^.*Finished computing initial states:[[:space:]]*/, "", s)
      sub(/[^0-9].*$/, "", s)
      print s
      found = 1
      exit
    }
    /[Ii]nitial [Ss]tates?[[:space:]]*[:=][[:space:]]*[0-9]+/ {
      s = $0
      sub(/^.*[Ii]nitial [Ss]tates?[[:space:]]*[:=][[:space:]]*/, "", s)
      sub(/[^0-9].*$/, "", s)
      print s
      found = 1
      exit
    }
    END {
      if (!found) {
        print ""
      }
    }
  ' <<<"${out}"
}

has_named_invariant_violation()
{
  local out="${1}"
  local inv="${2}"
  awk -v inv="${inv}" '
    BEGIN { matched = 0 }
    {
      line = $0
      if (line ~ /[Ii]nvariant/ && line ~ /[Vv]iolat/) {
        rest = line
        offset = 0
        while ((idx = index(rest, inv)) > 0) {
          abs_idx = offset + idx
          before = (abs_idx > 1) ? substr(line, abs_idx - 1, 1) : " "
          after = substr(line, abs_idx + length(inv), 1)
          if (before !~ /[A-Za-z0-9_]/ && after !~ /[A-Za-z0-9_]/) {
            matched = 1
            exit
          }
          offset = abs_idx
          rest = substr(line, offset + 1)
        }
      }
    }
    END { exit(matched ? 0 : 1) }
  ' <<<"${out}"
}

has_counterexample_trace()
{
  local out="${1}"
  grep -Eq '(The behavior up to this point is:|State 1:|Counterexample|Trace:)' <<<"${out}"
}

run_checker()
{
  local kind="${1}"
  local bin="${2}"
  local run_dir="${3}"
  local spec_copy="${4}"
  local cfg_copy="${5}"
  local meta_dir="${6}"

  local spec_name="" cfg_name=""
  spec_name="$(basename "${spec_copy}")"
  cfg_name="$(basename "${cfg_copy}")"

  case "${kind}" in
    tlc)
      (cd "${run_dir}" && "${bin}" -cleanup -metadir "${meta_dir}" -config "${cfg_name}" "${spec_name}" 2>&1)
      ;;
    manyan | tlx)
      (cd "${run_dir}" && "${bin}" -config "${cfg_name}" "${spec_name}" 2>&1)
      ;;
    tla)
      (cd "${run_dir}" && "${bin}" check "${spec_name}" --config "${cfg_name}" 2>&1)
      ;;
    *)
      (cd "${run_dir}" && "${bin}" -cleanup -metadir "${meta_dir}" -config "${cfg_name}" "${spec_name}" 2>&1)
      ;;
  esac
}

main()
{
  local spec_file=""
  local cfg_file=""
  local mutant_file=""
  local mutant_cfg=""
  local invariant_name=""
  local checker_kind="auto"
  local checker_bin=""
  local json_mode=0

  while (($# > 0))
  do
    case "${1}" in
      --spec)
        (($# >= 2)) || {
          printf 'tla-flip-check: --spec requires a file path.\n' >&2; exit "${EX_USAGE}"
        }
        spec_file="${2}"
        shift 2
        ;;
      --cfg)
        (($# >= 2)) || {
          printf 'tla-flip-check: --cfg requires a file path.\n' >&2; exit "${EX_USAGE}"
        }
        cfg_file="${2}"
        shift 2
        ;;
      --mutant)
        (($# >= 2)) || {
          printf 'tla-flip-check: --mutant requires a file path.\n' >&2; exit "${EX_USAGE}"
        }
        mutant_file="${2}"
        shift 2
        ;;
      --mutant-cfg)
        (($# >= 2)) || {
          printf 'tla-flip-check: --mutant-cfg requires a file path.\n' >&2; exit "${EX_USAGE}"
        }
        mutant_cfg="${2}"
        shift 2
        ;;
      --invariant)
        (($# >= 2)) || {
          printf 'tla-flip-check: --invariant requires a name.\n' >&2; exit "${EX_USAGE}"
        }
        invariant_name="${2}"
        shift 2
        ;;
      --checker)
        (($# >= 2)) || {
          printf 'tla-flip-check: --checker requires auto|tlc|manyan|tlx|tla.\n' >&2; exit "${EX_USAGE}"
        }
        checker_kind="${2}"
        shift 2
        ;;
      --checker-bin)
        (($# >= 2)) || {
          printf 'tla-flip-check: --checker-bin requires an executable path.\n' >&2; exit "${EX_USAGE}"
        }
        checker_bin="${2}"
        shift 2
        ;;
      --json)
        json_mode=1
        shift
        ;;
      -h | --help)
        usage
        exit 0
        ;;
      *)
        printf 'tla-flip-check: parse_args failed: unknown argument "%s". Recovery: run tla-flip-check.sh --help.\n' "${1}" >&2
        exit "${EX_USAGE}"
        ;;
    esac
  done

  if [[ -z "${spec_file}" || -z "${cfg_file}" || -z "${mutant_file}" || -z "${invariant_name}" ]]
  then
    printf 'tla-flip-check: validate_args failed: --spec, --cfg, --mutant, and --invariant are all required.\n' >&2
    exit "${EX_USAGE}"
  fi
  if [[ -z "${mutant_cfg}" ]]
  then
    mutant_cfg="${cfg_file}"
  fi

  local f=""
  for f in "${spec_file}" "${cfg_file}" "${mutant_file}" "${mutant_cfg}"
  do
    if [[ ! -f "${f}" || ! -r "${f}" ]]
    then
      printf 'tla-flip-check: read_input failed: "%s" does not exist or is unreadable.\n' "${f}" >&2
      exit "${EX_USAGE}"
    fi
  done

  if [[ -n "${checker_bin}" ]]
  then
    if [[ ! -x "${checker_bin}" ]]
    then
      printf 'tla-flip-check: locate_checker failed: "%s" is not executable.\n' "${checker_bin}" >&2
      exit "${EX_UNAVAILABLE}"
    fi
    if [[ "${checker_kind}" == "auto" ]]
    then
      case "$(basename "${checker_bin}")" in
        *manyan*) checker_kind="manyan" ;;
        *tlx*) checker_kind="tlx" ;;
        tla) checker_kind="tla" ;;
        *) checker_kind="tlc" ;;
      esac
    fi
  else
    if [[ "${checker_kind}" == "auto" ]]
    then
      local cand=""
      for cand in tlc manyan tlx tla
      do
        checker_bin="$(command -v "${cand}" 2>/dev/null || true)"
        if [[ -n "${checker_bin}" ]]
        then
          checker_kind="${cand}"
          break
        fi
      done
    else
      checker_bin="$(command -v "${checker_kind}" 2>/dev/null || true)"
    fi
    if [[ -z "${checker_bin}" || ! -x "${checker_bin}" ]]
    then
      printf 'tla-flip-check: locate_checker failed: no supported TLA+ checker (tlc/manyan/tlx/tla) found on PATH. Recovery: install artagon/formal/manyan or artagon/formal/tlaplus.\n' >&2
      exit "${EX_UNAVAILABLE}"
    fi
  fi

  local tmp_base="${TMPDIR:-/tmp}"
  tmp_base="${tmp_base%/}"
  WORK_TMP="$(mktemp -d "${tmp_base}/tla-flip-check.XXXXXX")"
  local base_dir="${WORK_TMP}/base"
  local mut_dir="${WORK_TMP}/mutant"
  local base_meta="${WORK_TMP}/meta-base"
  local mut_meta="${WORK_TMP}/meta-mutant"
  mkdir -p "${base_dir}" "${mut_dir}" "${base_meta}" "${mut_meta}"

  local base_mod="" mut_mod=""
  base_mod="$(extract_module_name "${spec_file}")"
  mut_mod="$(extract_module_name "${mutant_file}")"

  local base_spec_copy="${base_dir}/${base_mod}.tla"
  local base_cfg_copy="${base_dir}/${base_mod}.cfg"
  local mut_spec_copy="${mut_dir}/${mut_mod}.tla"
  local mut_cfg_copy="${mut_dir}/${mut_mod}.cfg"

  cp "${spec_file}" "${base_spec_copy}"
  cp "${cfg_file}" "${base_cfg_copy}"
  cp "${mutant_file}" "${mut_spec_copy}"
  cp "${mutant_cfg}" "${mut_cfg_copy}"

  local -a failures=()

  # Phase 1: Baseline run (must parse cleanly, exit 0, and generate >= 1 initial state).
  local base_out="" base_rc=0 base_status="pass" base_init_states="0"
  base_out="$(run_checker "${checker_kind}" "${checker_bin}" "${base_dir}" "${base_spec_copy}" "${base_cfg_copy}" "${base_meta}")" || base_rc=$?

  local parsed_init=""
  parsed_init="$(extract_initial_states "${base_out}")"
  if [[ -n "${parsed_init}" ]]
  then
    base_init_states="${parsed_init}"
  fi

  local base_parse_err=0
  if has_parse_or_semantic_error "${base_out}"
  then
    base_parse_err=1
  fi

  if ((base_parse_err == 1))
  then
    base_status="fail"
    failures+=("baseline_parse_error: baseline specification failed parsing or semantic analysis")
  elif ((base_rc != 0))
  then
    base_status="fail"
    failures+=("baseline_failed: baseline model check exited with code ${base_rc}")
  elif [[ -z "${parsed_init}" ]] || ((10#${base_init_states} < 1))
  then
    base_status="fail"
    failures+=("empty_init: baseline generated fewer than 1 initial state (observed: ${parsed_init:-none})")
  fi

  # Phase 2: Mutant run (must NOT be a parse error, MUST fail non-zero with named invariant + trace).
  local mut_out="" mut_rc=0 mut_status="pass" mut_named_violation="false" mut_has_trace="false"
  mut_out="$(run_checker "${checker_kind}" "${checker_bin}" "${mut_dir}" "${mut_spec_copy}" "${mut_cfg_copy}" "${mut_meta}")" || mut_rc=$?

  local mut_parse_err=0
  if has_parse_or_semantic_error "${mut_out}"
  then
    mut_parse_err=1
  fi

  if has_named_invariant_violation "${mut_out}" "${invariant_name}"
  then
    mut_named_violation="true"
  fi
  if has_counterexample_trace "${mut_out}"
  then
    mut_has_trace="true"
  fi

  if ((mut_parse_err == 1))
  then
    mut_status="fail"
    failures+=("mutant_parse_error: mutant failed parsing/semantic analysis (parse errors are never valid flip violations)")
  elif ((mut_rc == 0)) || grep -Fq 'No error has been found' <<<"${mut_out}"
  then
    mut_status="fail"
    failures+=("tautology_mutant: mutant passed model checking without violating invariant ${invariant_name}")
  elif [[ "${mut_named_violation}" != "true" ]]
  then
    mut_status="fail"
    failures+=("wrong_or_unnamed_violation: mutant failed (exit ${mut_rc}) without naming invariant ${invariant_name}")
  elif [[ "${mut_has_trace}" != "true" ]]
  then
    mut_status="fail"
    failures+=("missing_counterexample_trace: mutant violation of ${invariant_name} lacked a counterexample trace")
  fi

  local overall="pass"
  if ((${#failures[@]} > 0))
  then
    overall="fail"
  fi

  if ((json_mode == 1))
  then
    local failures_json="[]"
    if ((${#failures[@]} > 0))
    then
      failures_json="$(json_array "${failures[@]}")"
    fi
    printf '{\n'
    printf '  "tool": "tla-flip-check",\n'
    printf '  "mutations": "none",\n'
    printf '  "checker": "%s",\n' "$(json_escape "${checker_kind}")"
    printf '  "invariant": "%s",\n' "$(json_escape "${invariant_name}")"
    printf '  "verdict": "%s",\n' "${overall}"
    printf '  "baseline": { "status": "%s", "exit_code": %d, "initial_states": %d },\n' \
      "${base_status}" "${base_rc}" "${base_init_states}"
    printf '  "mutant": { "status": "%s", "exit_code": %d, "named_violation": %s, "counterexample_trace": %s },\n' \
      "${mut_status}" "${mut_rc}" "${mut_named_violation}" "${mut_has_trace}"
    printf '  "failures": %s\n' "${failures_json}"
    printf '}\n'
  else
    printf 'tla-flip-check verdict=%s mutations=none checker=%s invariant=%s\n' \
      "${overall}" "${checker_kind}" "${invariant_name}"
    printf '  baseline=%s (exit=%d, initial_states=%d)\n' "${base_status}" "${base_rc}" "${base_init_states}"
    printf '  mutant=%s (exit=%d, named_violation=%s, trace=%s)\n' \
      "${mut_status}" "${mut_rc}" "${mut_named_violation}" "${mut_has_trace}"
  fi

  if [[ "${overall}" == "pass" ]]
  then
    exit 0
  fi
  exit "${EX_FAIL}"
}

main "$@"
