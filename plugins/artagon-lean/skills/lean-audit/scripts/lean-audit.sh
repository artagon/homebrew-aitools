#!/bin/bash
# lean-audit.sh — deterministic read-only Lean 4 soundness & anti-cheat gate.
#
# Enforces six independent soundness gates (exits non-zero if ANY enabled gate fails):
#   1. Comment/string-stripped static anti-cheat scan:
#      sorry, sorryAx, admit, axiom, @[implemented_by], @[extern], @[csimp],
#      unsafe, native_decide.
#   2. Optional structural ast-grep anti-cheat scan (--structural,
#      --ast-grep-config PATH, or FORMAL_AST_GREP_CONFIG) using explicit
#      `--custom-languages allow` (never auto-trust) and bundled YAML rules.
#   3. Strict `#print axioms` allowlist ({propext, Classical.choice, Quot.sound})
#      executed in an isolated mktemp -d probe (zero writes to repo).
#   4. Target-statement fidelity against --challenge-file (plus optional
#      `lake comparator` via --use-comparator).
#   5. Stale `.olean` clean-build guard (lean4#15880) when --project-dir is set
#      (with optional isolated --clean-sandbox-build inside mktemp -d).
#   6. Fresh kernel replay via `lake env leanchecker --fresh`.
#
# Strictly read-only on caller workspace ("mutations": "none").
# Exit codes: 0 all checks passed; 1 soundness failure; 64 usage error;
# 69 required executable or requested grammar unavailable. Bash 3.2+ compatible.
# shellcheck disable=SC2311,SC2312
set -euo pipefail

readonly EX_FAIL=1
readonly EX_USAGE=64
readonly EX_UNAVAILABLE=69

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd -P)"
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
Usage: lean-audit.sh --file PATH [OPTIONS]

Deterministic read-only soundness and anti-cheat gate for Lean 4 proofs.

Options:
  --file PATH             Target .lean file to audit (required)
  --theorem NAME          Theorem/declaration name for #print axioms allowlist (repeatable)
  --challenge-file PATH   Reference target-statement .lean file (detects signature drift)
  --project-dir PATH      Lake project root (enables stale-.olean guard & leanchecker --fresh)
  --module NAME           Lean module name for leanchecker / import probe (e.g. Demo.Proof)
  --use-comparator        Also execute `lake comparator` against --challenge-file
  --clean-sandbox-build   Copy --project-dir to mktemp -d and run clean `lake build` before leanchecker
  --lean-bin PATH         Override lean executable (default: lean on PATH)
  --lake-bin PATH         Override lake executable (default: lake on PATH)
  --structural            Enable structural ast-grep anti-cheat scan (explicit --custom-languages allow)
  --ast-grep-config PATH  Grammar sgconfig.yml path (implies --structural; also via FORMAL_AST_GREP_CONFIG)
  --ast-grep-bin PATH     Override ast-grep executable (default: ast-grep on PATH)
  --json                  Emit machine-readable JSON summary
  -h, --help              Show this help and exit 0

Exit codes:
  0   All enabled soundness gates passed
  1   One or more soundness checks failed
  64  Usage error
  69  Required lean, lake, ast-grep, jq, or requested tree-sitter-lean grammar unavailable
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

# Strip Lean `--` line comments, nested `/- ... -/` block comments, and `"..."` strings.
strip_lean_comments()
{
  local target="${1}"
  awk '
  BEGIN {
    block_depth = 0
    in_string = 0
  }
  {
    line = $0
    n = length(line)
    out = ""
    i = 1
    while (i <= n) {
      ch = substr(line, i, 1)
      nxt = (i < n) ? substr(line, i + 1, 1) : ""
      if (block_depth > 0) {
        if (ch == "/" && nxt == "-") {
          block_depth++
          i += 2
        } else if (ch == "-" && nxt == "/") {
          block_depth--
          i += 2
          out = out " "
        } else {
          i++
        }
      } else if (in_string) {
        if (ch == "\\" && i < n) {
          i += 2
        } else if (ch == "\"") {
          in_string = 0
          i++
          out = out " "
        } else {
          i++
        }
      } else {
        if (ch == "-" && nxt == "-") {
          break
        } else if (ch == "/" && nxt == "-") {
          block_depth++
          i += 2
          out = out " "
        } else if (ch == "\"") {
          in_string = 1
          i++
          out = out " "
        } else {
          out = out ch
          i++
        }
      }
    }
    print NR "\t" out
  }
  ' "${target}"
}

static_scan_lean()
{
  local target="${1}"
  strip_lean_comments "${target}" | awk -F '\t' '
  {
    ln = $1
    code = $2
    if (code ~ /(^|[^A-Za-z0-9_'\''])(sorry|sorryAx)([^A-Za-z0-9_'\'']|$)/) {
      printf "sorry:line %s:sorry/sorryAx leaves proof obligations unproven\n", ln
    }
    if (code ~ /(^|[^A-Za-z0-9_'\''])admit([^A-Za-z0-9_'\'']|$)/) {
      printf "admit:line %s:admit tactic leaves proof obligations unproven\n", ln
    }
    if (code ~ /^[[:space:]]*(private[[:space:]]+|protected[[:space:]]+|noncomputable[[:space:]]+|unsafe[[:space:]]+)*axiom([[:space:]]|$)/) {
      printf "axiom_decl:line %s:custom axiom declaration expands the trusted base\n", ln
    }
    if (code ~ /@\[[^]]*implemented_by[^]]*\]/) {
      printf "implemented_by:line %s:@[implemented_by] substitutes runtime code outside the kernel\n", ln
    }
    if (code ~ /@\[[^]]*extern[^]]*\]/) {
      printf "extern_attr:line %s:@[extern] binds unverified foreign code\n", ln
    }
    if (code ~ /@\[[^]]*csimp[^]]*\]/) {
      printf "csimp_attr:line %s:@[csimp] replaces compiled definitions outside kernel proofs\n", ln
    }
    if (code ~ /(^|[^A-Za-z0-9_'\''])unsafe([^A-Za-z0-9_'\'']|$)/) {
      printf "unsafe_kw:line %s:unsafe bypasses Lean kernel soundness guarantees\n", ln
    }
    if (code ~ /(^|[^A-Za-z0-9_'\''])native_decide([^A-Za-z0-9_'\'']|$)/) {
      printf "native_decide:line %s:native_decide trusts compiler evaluation (Lean.ofReduceBool/Lean.trustCompiler)\n", ln
    }
  }
  '
}

# Extract normalized `theorem` / `lemma` / `def` statement headers (up to `:=` or `where`).
extract_lean_headers()
{
  local target="${1}"
  strip_lean_comments "${target}" | awk -F '\t' '
  function emit_buf(    s) {
    if (buf != "") {
      s = buf
      gsub(/[[:space:]]+/, " ", s)
      sub(/^[[:space:]]+/, "", s)
      sub(/[[:space:]]+$/, "", s)
      if (s != "") {
        print s
      }
      buf = ""
      in_hdr = 0
    }
  }
  BEGIN {
    in_hdr = 0
    buf = ""
  }
  {
    code = $2
    if (!in_hdr) {
      if (code ~ /^[[:space:]]*(private[[:space:]]+|protected[[:space:]]+|noncomputable[[:space:]]+)*(theorem|lemma|def)[[:space:]]+/) {
        in_hdr = 1
        buf = code
      }
    } else {
      buf = buf " " code
    }
    if (in_hdr) {
      if (match(buf, /:=/)) {
        buf = substr(buf, 1, RSTART - 1)
        emit_buf()
      } else if (match(buf, /(^|[[:space:]])where([[:space:]]|$)/)) {
        buf = substr(buf, 1, RSTART - 1)
        emit_buf()
      }
    }
  }
  END {
    emit_buf()
  }
  '
}

trim_ws()
{
  local s="${1}"
  s="${s#"${s%%[![:space:]]*}"}"
  s="${s%"${s##*[![:space:]]}"}"
  printf '%s' "${s}"
}

extract_custom_languages_block()
{
  local cfg_path="${1}"
  awk '
    /^customLanguages:[[:space:]]*(#.*)?$/ {
      in_block = 1
      print
      next
    }
    in_block {
      if ($0 ~ /^[A-Za-z_][A-Za-z0-9_-]*:/ && $0 !~ /^[[:space:]]/) {
        in_block = 0
        next
      }
      print
    }
  ' "${cfg_path}"
}

discover_lean_grammar_lib()
{
  local prefix="" dir="" cand=""
  local -a dirs=()
  if [[ -n "${HOMEBREW_PREFIX:-}" ]]
  then
    dirs+=("${HOMEBREW_PREFIX%/}/opt/tree-sitter-lean/lib")
  fi
  if command -v brew >/dev/null 2>&1
  then
    prefix="$(brew --prefix 2>/dev/null || true)"
    if [[ -n "${prefix}" ]]
    then
      dirs+=("${prefix}/opt/tree-sitter-lean/lib")
    fi
  fi
  dirs+=(
    "/opt/homebrew/opt/tree-sitter-lean/lib"
    "/usr/local/opt/tree-sitter-lean/lib"
  )
  for dir in "${dirs[@]}"
  do
    for cand in "${dir}/libtree-sitter-lean.dylib" "${dir}/libtree-sitter-lean.so"
    do
      if [[ -f "${cand}" && -r "${cand}" ]]
      then
        printf '%s' "${cand}"
        return 0
      fi
    done
  done
  return 0
}

render_structural_sgconfig()
{
  local out_cfg="${1}"
  local rules_dir="${2}"
  local grammar_cfg="${3}"
  local grammar_lib="${4}"

  {
    printf 'ruleDirs:\n'
    printf '  - "%s"\n' "${rules_dir}"
    if [[ -n "${grammar_cfg}" ]]
    then
      extract_custom_languages_block "${grammar_cfg}"
    else
      printf 'customLanguages:\n'
      printf '  lean:\n'
      printf '    libraryPath: "%s"\n' "${grammar_lib}"
      printf '    languageSymbol: tree_sitter_lean\n'
      printf '    extensions:\n'
      printf '      - lean\n'
      printf '    expandoChar: "_"\n'
    fi
  } >"${out_cfg}"
}

main()
{
  local target_file=""
  local -a theorems=()
  local challenge_file=""
  local project_dir=""
  local module_name=""
  local use_comparator=0
  local clean_sandbox_build=0
  local lean_bin=""
  local lake_bin=""
  local structural_mode=0
  local ast_grep_config=""
  local ast_grep_bin=""
  local json_mode=0

  while (($# > 0))
  do
    case "${1}" in
      --file)
        if (($# < 2))
        then
          printf 'lean-audit: parse_args failed: --file requires a path.\n' >&2
          exit "${EX_USAGE}"
        fi
        target_file="${2}"
        shift 2
        ;;
      --theorem)
        if (($# < 2))
        then
          printf 'lean-audit: parse_args failed: --theorem requires a declaration name.\n' >&2
          exit "${EX_USAGE}"
        fi
        theorems+=("${2}")
        shift 2
        ;;
      --challenge-file)
        if (($# < 2))
        then
          printf 'lean-audit: parse_args failed: --challenge-file requires a path.\n' >&2
          exit "${EX_USAGE}"
        fi
        challenge_file="${2}"
        shift 2
        ;;
      --project-dir)
        if (($# < 2))
        then
          printf 'lean-audit: parse_args failed: --project-dir requires a directory path.\n' >&2
          exit "${EX_USAGE}"
        fi
        project_dir="${2}"
        shift 2
        ;;
      --module)
        if (($# < 2))
        then
          printf 'lean-audit: parse_args failed: --module requires a module name.\n' >&2
          exit "${EX_USAGE}"
        fi
        module_name="${2}"
        shift 2
        ;;
      --use-comparator)
        use_comparator=1
        shift
        ;;
      --clean-sandbox-build)
        clean_sandbox_build=1
        shift
        ;;
      --lean-bin)
        if (($# < 2))
        then
          printf 'lean-audit: parse_args failed: --lean-bin requires an executable path.\n' >&2
          exit "${EX_USAGE}"
        fi
        lean_bin="${2}"
        shift 2
        ;;
      --lake-bin)
        if (($# < 2))
        then
          printf 'lean-audit: parse_args failed: --lake-bin requires an executable path.\n' >&2
          exit "${EX_USAGE}"
        fi
        lake_bin="${2}"
        shift 2
        ;;
      --structural)
        structural_mode=1
        shift
        ;;
      --ast-grep-config)
        if (($# < 2))
        then
          printf 'lean-audit: parse_args failed: --ast-grep-config requires a sgconfig.yml path.\n' >&2
          exit "${EX_USAGE}"
        fi
        ast_grep_config="${2}"
        structural_mode=1
        shift 2
        ;;
      --ast-grep-bin)
        if (($# < 2))
        then
          printf 'lean-audit: parse_args failed: --ast-grep-bin requires an executable path.\n' >&2
          exit "${EX_USAGE}"
        fi
        ast_grep_bin="${2}"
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
        printf 'lean-audit: parse_args failed: unknown argument "%s". Recovery: run lean-audit.sh --help.\n' "${1}" >&2
        exit "${EX_USAGE}"
        ;;
    esac
  done

  if [[ -z "${target_file}" ]]
  then
    printf 'lean-audit: validate_args failed: --file is required. Recovery: run lean-audit.sh --file path/to/Proof.lean.\n' >&2
    exit "${EX_USAGE}"
  fi
  if [[ ! -f "${target_file}" || ! -r "${target_file}" ]]
  then
    printf 'lean-audit: read_target failed: "%s" does not exist or is unreadable.\n' "${target_file}" >&2
    exit "${EX_USAGE}"
  fi
  if [[ -n "${challenge_file}" && (! -f "${challenge_file}" || ! -r "${challenge_file}") ]]
  then
    printf 'lean-audit: read_challenge failed: "%s" does not exist or is unreadable.\n' "${challenge_file}" >&2
    exit "${EX_USAGE}"
  fi
  if [[ -n "${project_dir}" && ! -d "${project_dir}" ]]
  then
    printf 'lean-audit: read_project failed: "%s" is not a directory.\n' "${project_dir}" >&2
    exit "${EX_USAGE}"
  fi
  if ((use_comparator == 1)) && [[ -z "${challenge_file}" ]]
  then
    printf 'lean-audit: validate_args failed: --use-comparator requires --challenge-file.\n' >&2
    exit "${EX_USAGE}"
  fi

  if [[ -z "${ast_grep_config}" && -n "${FORMAL_AST_GREP_CONFIG:-}" ]]
  then
    ast_grep_config="${FORMAL_AST_GREP_CONFIG}"
    structural_mode=1
  fi
  if [[ -n "${ast_grep_config}" && (! -f "${ast_grep_config}" || ! -r "${ast_grep_config}") ]]
  then
    printf 'lean-audit: read_ast_grep_config failed: "%s" does not exist or is unreadable.\n' "${ast_grep_config}" >&2
    exit "${EX_USAGE}"
  fi

  local rules_dir="${SCRIPT_DIR}/../assets/ast-grep-rules"
  local resolved_grammar_cfg=""
  local resolved_grammar_lib=""
  if ((structural_mode == 1))
  then
    if [[ ! -d "${rules_dir}" ]]
    then
      printf 'lean-audit: locate_rules failed: bundled rules directory missing at "%s".\n' "${rules_dir}" >&2
      exit "${EX_UNAVAILABLE}"
    fi
    if [[ -z "${ast_grep_bin}" ]]
    then
      ast_grep_bin="$(command -v ast-grep 2>/dev/null || true)"
    fi
    if [[ -z "${ast_grep_bin}" || ! -x "${ast_grep_bin}" ]]
    then
      printf 'lean-audit: locate_ast_grep failed: ast-grep executable not found. Recovery: install artagon/aitools/ast-grep-valhalla or pass --ast-grep-bin.\n' >&2
      exit "${EX_UNAVAILABLE}"
    fi
    if ! command -v jq >/dev/null 2>&1
    then
      printf 'lean-audit: locate_jq failed: jq is required for --structural output parsing. Recovery: install jq.\n' >&2
      exit "${EX_UNAVAILABLE}"
    fi
    if [[ -n "${ast_grep_config}" ]]
    then
      resolved_grammar_cfg="${ast_grep_config}"
    elif command -v formal-ast-grep-config >/dev/null 2>&1
    then
      resolved_grammar_cfg="$(formal-ast-grep-config --path 2>/dev/null || true)"
    fi
    if [[ -n "${resolved_grammar_cfg}" && (! -f "${resolved_grammar_cfg}" || ! -r "${resolved_grammar_cfg}") ]]
    then
      printf 'lean-audit: read_ast_grep_config failed: resolved grammar config "%s" is unreadable.\n' "${resolved_grammar_cfg}" >&2
      exit "${EX_UNAVAILABLE}"
    fi
    if [[ -z "${resolved_grammar_cfg}" ]]
    then
      resolved_grammar_lib="$(discover_lean_grammar_lib)"
    fi
    if [[ -z "${resolved_grammar_cfg}" && -z "${resolved_grammar_lib}" ]]
    then
      printf 'lean-audit: locate_grammar failed: tree-sitter-lean grammar not found. Recovery: pass --ast-grep-config, set FORMAL_AST_GREP_CONFIG, enter a formal-nix shell, or install artagon/formal/tree-sitter-lean.\n' >&2
      exit "${EX_UNAVAILABLE}"
    fi
    if [[ -n "${resolved_grammar_cfg}" ]]
    then
      local custom_block=""
      custom_block="$(extract_custom_languages_block "${resolved_grammar_cfg}")"
      if [[ -z "${custom_block}" ]]
      then
        printf 'lean-audit: validate_ast_grep_config failed: "%s" has no customLanguages block.\n' "${resolved_grammar_cfg}" >&2
        exit "${EX_USAGE}"
      fi
    fi
  fi

  if ((${#theorems[@]} > 0))
  then
    if [[ -z "${lean_bin}" ]]
    then
      lean_bin="$(command -v lean 2>/dev/null || true)"
    fi
    if [[ -z "${lean_bin}" || ! -x "${lean_bin}" ]]
    then
      printf 'lean-audit: locate_lean failed: lean executable not found. Recovery: install elan-init or pass --lean-bin.\n' >&2
      exit "${EX_UNAVAILABLE}"
    fi
  fi

  if [[ -n "${project_dir}" ]] || ((use_comparator == 1))
  then
    if [[ -z "${lake_bin}" ]]
    then
      lake_bin="$(command -v lake 2>/dev/null || true)"
    fi
    if [[ -z "${lake_bin}" || ! -x "${lake_bin}" ]]
    then
      printf 'lean-audit: locate_lake failed: lake executable not found. Recovery: install elan-init or pass --lake-bin.\n' >&2
      exit "${EX_UNAVAILABLE}"
    fi
  fi

  WORK_TMP="$(mktemp -d "${TMPDIR:-/tmp}/lean-audit.XXXXXX")"

  local -a failures=()

  # Gate 1: Static anti-cheat scan.
  local -a static_findings=()
  local scan_out="" line=""
  scan_out="$(static_scan_lean "${target_file}")"
  if [[ -n "${scan_out}" ]]
  then
    while IFS= read -r line
    do
      if [[ -n "${line}" ]]
      then
        static_findings+=("${line}")
      fi
    done <<<"${scan_out}"
  fi
  local static_status="pass"
  if ((${#static_findings[@]} > 0))
  then
    static_status="fail"
    failures+=("static anti-cheat scan detected ${#static_findings[@]} violation(s)")
  fi

  # Gate 1b: Optional structural ast-grep anti-cheat scan (explicit --custom-languages allow).
  local structural_status="skipped"
  local -a structural_findings=()
  if ((structural_mode == 1))
  then
    local sg_cfg="${WORK_TMP}/sgconfig.yml"
    local sg_out_file="${WORK_TMP}/sg.out"
    local sg_err_file="${WORK_TMP}/sg.err"
    render_structural_sgconfig "${sg_cfg}" "${rules_dir}" "${resolved_grammar_cfg}" "${resolved_grammar_lib}"

    local sg_rc=0
    "${ast_grep_bin}" scan \
      --config "${sg_cfg}" \
      --custom-languages allow \
      --json=compact \
      "${target_file}" >"${sg_out_file}" 2>"${sg_err_file}" || sg_rc=$?

    if jq -e 'type == "array"' "${sg_out_file}" >/dev/null 2>&1
    then
      local sg_parsed=""
      sg_parsed="$(jq -r '.[] | "\(.ruleId):line \((.range.start.line // 0) + 1):\(.message)"' "${sg_out_file}")"
      if [[ -n "${sg_parsed}" ]]
      then
        while IFS= read -r line
        do
          if [[ -n "${line}" ]]
          then
            structural_findings+=("${line}")
          fi
        done <<<"${sg_parsed}"
      fi
      if ((${#structural_findings[@]} > 0))
      then
        structural_status="fail"
        failures+=("structural ast-grep scan detected ${#structural_findings[@]} violation(s)")
      elif ((sg_rc != 0))
      then
        structural_status="fail"
        failures+=("structural ast-grep scan exited with code ${sg_rc}")
      else
        structural_status="pass"
      fi
    else
      structural_status="fail"
      failures+=("structural ast-grep scan failed to produce JSON output (exit ${sg_rc})")
    fi
  fi

  # Gate 2: Target-statement fidelity + optional `lake comparator`.
  local stmt_status="skipped"
  local comparator_status="skipped"
  local -a stmt_findings=()
  if [[ -n "${challenge_file}" ]]
  then
    local ch_headers="" tgt_headers="" hdr=""
    ch_headers="$(extract_lean_headers "${challenge_file}")"
    tgt_headers="$(extract_lean_headers "${target_file}")"
    if [[ -z "${ch_headers}" ]]
    then
      stmt_status="fail"
      stmt_findings+=("challenge file contains zero extractable theorem/lemma/def declarations")
      failures+=("challenge file had zero declarations to verify")
    else
      stmt_status="pass"
      while IFS= read -r hdr
      do
        [[ -n "${hdr}" ]] || continue
        if ! grep -Fqx -- "${hdr}" <<<"${tgt_headers}"
        then
          stmt_status="fail"
          stmt_findings+=("statement_drift: missing or altered declaration: ${hdr}")
        fi
      done <<<"${ch_headers}"
      if [[ "${stmt_status}" == "fail" ]]
      then
        failures+=("target statement drift detected against challenge file")
      fi
    fi

    if ((use_comparator == 1))
    then
      local comp_out="" comp_rc=0
      if [[ -n "${project_dir}" ]]
      then
        comp_out="$(cd "${project_dir}" && "${lake_bin}" comparator "${challenge_file}" "${target_file}" 2>&1)" || comp_rc=$?
      else
        comp_out="$("${lake_bin}" comparator "${challenge_file}" "${target_file}" 2>&1)" || comp_rc=$?
      fi
      if ((comp_rc == 0))
      then
        comparator_status="pass"
      else
        comparator_status="fail"
        failures+=("lake comparator exited with code ${comp_rc}: ${comp_out:0:200}")
      fi
    fi
  fi

  # Gate 3: Strict `#print axioms` allowlist check.
  local axioms_status="skipped"
  local -a disallowed_axioms=()
  local -a observed_axioms=()
  if ((${#theorems[@]} > 0))
  then
    axioms_status="pass"
    local probe_file="${WORK_TMP}/AxiomProbe.lean"
    if [[ -n "${project_dir}" && -n "${module_name}" ]]
    then
      printf 'import %s\n' "${module_name}" >"${probe_file}"
    else
      cat "${target_file}" >"${probe_file}"
      printf '\n' >>"${probe_file}"
    fi
    local thm=""
    for thm in "${theorems[@]}"
    do
      printf '#print axioms %s\n' "${thm}" >>"${probe_file}"
    done

    local ax_out="" ax_rc=0
    if [[ -n "${project_dir}" ]]
    then
      ax_out="$(cd "${project_dir}" && "${lake_bin}" env "${lean_bin}" "${probe_file}" 2>&1)" || ax_rc=$?
    else
      ax_out="$("${lean_bin}" "${probe_file}" 2>&1)" || ax_rc=$?
    fi

    if ((ax_rc != 0))
    then
      axioms_status="fail"
      failures+=("lean #print axioms probe exited with code ${ax_rc}")
    else
      # Parse every reported axiom line.
      while IFS= read -r line
      do
        case "${line}" in
          *"depends on axioms: ["*"]"*)
            local list_part="${line#*depends on axioms: \[}"
            list_part="${list_part%%\]*}"
            local rest="${list_part}," tok=""
            while [[ -n "${rest}" ]]
            do
              tok="$(trim_ws "${rest%%,*}")"
              rest="${rest#*,}"
              [[ -n "${tok}" ]] || continue
              observed_axioms+=("${tok}")
              case "${tok}" in
                propext | Classical.choice | Quot.sound)
                  ;;
                *)
                  axioms_status="fail"
                  disallowed_axioms+=("${tok}")
                  ;;
              esac
            done
            ;;
          *)
            ;;
        esac
      done <<<"${ax_out}"

      # Verify every requested theorem actually produced an axiom report line.
      for thm in "${theorems[@]}"
      do
        if ! grep -Eq "'${thm}' (does not depend on any axioms|depends on axioms: \[)" <<<"${ax_out}"
        then
          axioms_status="fail"
          failures+=("theorem '${thm}' was not reported by #print axioms")
        fi
      done

      if ((${#disallowed_axioms[@]} > 0))
      then
        failures+=("disallowed axiom(s) detected: ${disallowed_axioms[*]}")
      fi
    fi
  fi

  # Gate 4 & 5: Stale `.olean` clean-build guard (lean4#15880) & `lake env leanchecker --fresh`.
  local olean_status="skipped"
  local leanchecker_status="skipped"
  local leanchecker_rc=0
  if [[ -n "${project_dir}" ]]
  then
    local exec_proj="${project_dir}"
    if ((clean_sandbox_build == 1))
    then
      exec_proj="${WORK_TMP}/sandbox-proj"
      cp -R "${project_dir}" "${exec_proj}"
      local build_out="" build_rc=0
      build_out="$(cd "${exec_proj}" && "${lake_bin}" clean 2>&1 && "${lake_bin}" build 2>&1)" || build_rc=$?
      if ((build_rc != 0))
      then
        olean_status="fail"
        failures+=("isolated clean sandbox build failed (exit ${build_rc}): ${build_out:0:200}")
      else
        olean_status="pass"
      fi
    else
      if [[ -n "${module_name}" ]]
      then
        local mod_rel="${module_name//.//}.olean"
        local olean_cand="" found_olean=""
        for olean_cand in \
          "${exec_proj}/.lake/build/lib/lean/${mod_rel}" \
          "${exec_proj}/.lake/build/lib/${mod_rel}"
        do
          if [[ -f "${olean_cand}" ]]
          then
            found_olean="${olean_cand}"
            break
          fi
        done
        if [[ -z "${found_olean}" ]]
        then
          olean_status="fail"
          failures+=("stale_olean: missing .olean for module ${module_name}; run clean lake build before auditing (lean4#15880)")
        elif [[ "${target_file}" -nt "${found_olean}" ]]
        then
          olean_status="fail"
          failures+=("stale_olean: ${target_file} is newer than ${found_olean}; run clean lake build to prevent lean4#15880 cache staleness")
        else
          olean_status="pass"
        fi
      else
        olean_status="pass"
      fi
    fi

    local -a lc_cmd=("${lake_bin}" env leanchecker --fresh)
    if [[ -n "${module_name}" ]]
    then
      lc_cmd+=("${module_name}")
    fi
    local lc_out=""
    lc_out="$(cd "${exec_proj}" && "${lc_cmd[@]}" 2>&1)" || leanchecker_rc=$?
    if ((leanchecker_rc == 0))
    then
      leanchecker_status="pass"
    else
      leanchecker_status="fail"
      failures+=("lake env leanchecker --fresh failed (exit ${leanchecker_rc}): ${lc_out:0:200}")
    fi
  fi

  local overall="pass"
  if ((${#failures[@]} > 0))
  then
    overall="fail"
  fi

  if ((json_mode == 1))
  then
    local static_json="[]" structural_json="[]" stmt_json="[]" observed_json="[]" disallowed_json="[]" failures_json="[]"
    if ((${#static_findings[@]} > 0))
    then
      static_json="$(json_array "${static_findings[@]}")"
    fi
    if ((${#structural_findings[@]} > 0))
    then
      structural_json="$(json_array "${structural_findings[@]}")"
    fi
    if ((${#stmt_findings[@]} > 0))
    then
      stmt_json="$(json_array "${stmt_findings[@]}")"
    fi
    if ((${#observed_axioms[@]} > 0))
    then
      observed_json="$(json_array "${observed_axioms[@]}")"
    fi
    if ((${#disallowed_axioms[@]} > 0))
    then
      disallowed_json="$(json_array "${disallowed_axioms[@]}")"
    fi
    if ((${#failures[@]} > 0))
    then
      failures_json="$(json_array "${failures[@]}")"
    fi
    printf '{\n'
    printf '  "tool": "lean-audit",\n'
    printf '  "mutations": "none",\n'
    printf '  "file": "%s",\n' "$(json_escape "${target_file}")"
    printf '  "verdict": "%s",\n' "${overall}"
    printf '  "checks": {\n'
    printf '    "static_anti_cheat": { "status": "%s", "findings": %s },\n' "${static_status}" "${static_json}"
    printf '    "structural_ast_grep": { "status": "%s", "findings": %s },\n' "${structural_status}" "${structural_json}"
    printf '    "axioms_allowlist": { "status": "%s", "observed": %s, "disallowed": %s },\n' "${axioms_status}" "${observed_json}" "${disallowed_json}"
    printf '    "target_statement": { "status": "%s", "findings": %s },\n' "${stmt_status}" "${stmt_json}"
    printf '    "lake_comparator": { "status": "%s" },\n' "${comparator_status}"
    printf '    "olean_freshness": { "status": "%s" },\n' "${olean_status}"
    printf '    "leanchecker_fresh": { "status": "%s", "exit_code": %d }\n' "${leanchecker_status}" "${leanchecker_rc}"
    printf '  },\n'
    printf '  "failures": %s\n' "${failures_json}"
    printf '}\n'
  else
    printf 'lean-audit verdict=%s mutations=none file=%s\n' "${overall}" "${target_file}"
    printf '  static_anti_cheat=%s (%d finding(s))\n' "${static_status}" "${#static_findings[@]}"
    printf '  structural_ast_grep=%s (%d finding(s))\n' "${structural_status}" "${#structural_findings[@]}"
    printf '  axioms_allowlist=%s (%d disallowed)\n' "${axioms_status}" "${#disallowed_axioms[@]}"
    printf '  target_statement=%s\n' "${stmt_status}"
    printf '  lake_comparator=%s\n' "${comparator_status}"
    printf '  olean_freshness=%s\n' "${olean_status}"
    printf '  leanchecker_fresh=%s (exit=%d)\n' "${leanchecker_status}" "${leanchecker_rc}"
    if ((${#structural_findings[@]} > 0))
    then
      local sf=""
      for sf in "${structural_findings[@]}"
      do
        printf '  structural_finding: %s\n' "${sf}"
      done
    fi
  fi

  if [[ "${overall}" == "pass" ]]
  then
    exit 0
  fi
  exit "${EX_FAIL}"
}

main "$@"
