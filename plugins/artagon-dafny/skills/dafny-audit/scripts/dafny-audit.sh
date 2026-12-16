#!/bin/bash
# dafny-audit.sh — deterministic read-only Dafny soundness & anti-cheat gate.
#
# Enforces five independent gates (exits non-zero if ANY enabled gate fails):
#   1. Comment/string-stripped static & structural anti-cheat scan:
#      {:verify false}, assume, {:axiom}, {:extern}, decreases *, and bodyless
#      method/lemma/function/predicate declarations.
#   2. Optional structural ast-grep anti-cheat scan (--structural,
#      --ast-grep-config PATH, or FORMAL_AST_GREP_CONFIG) using explicit
#      `--custom-languages allow` (never auto-trust) and bundled YAML rules.
#   3. Optional frozen specification-header SHA-256 verification
#      (--frozen-spec FILE or --spec-sha256 HEX --spec-lines N).
#   4. Separate `dafny verify` invocation (must exit 0 with 0 errors).
#   5. Separate `dafny audit` invocation (must exit 0 and report 0 findings).
#
# Strictly read-only: writes zero target/repo files ("mutations": "none").
# Exit codes: 0 all checks passed; 1 soundness/audit failure; 64 usage error;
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
Usage: dafny-audit.sh --file PATH [OPTIONS]

Deterministic read-only soundness and anti-cheat gate for Dafny (.dfy) files.
Runs static anti-cheat checks, optional frozen spec-header SHA-256 verification,
separate `dafny verify`, and separate `dafny audit`.

Options:
  --file PATH           Target .dfy file to audit (required)
  --frozen-spec PATH    Reference spec header file; leading N lines of --file must match SHA-256
  --spec-sha256 HEX     Expected 64-hex SHA-256 of the leading --spec-lines of --file
  --spec-lines N        Number of leading lines to hash when using --spec-sha256
  --dafny-bin PATH        Override dafny executable path (default: dafny on PATH)
  --solver-path PATH      Optional --solver-path forwarded to `dafny verify`
  --structural            Enable structural ast-grep anti-cheat scan (explicit --custom-languages allow)
  --ast-grep-config PATH  Grammar sgconfig.yml path (implies --structural; also via FORMAL_AST_GREP_CONFIG)
  --ast-grep-bin PATH     Override ast-grep executable path (default: ast-grep on PATH)
  --json                  Emit machine-readable JSON summary
  -h, --help              Show this help and exit 0

Exit codes:
  0   All enabled soundness gates passed (0 static/structural findings, spec match, verify ok, audit 0 findings)
  1   One or more soundness or verification checks failed
  64  Usage error
  69  Required dafny, ast-grep, jq, or requested tree-sitter-dafny grammar unavailable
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

compute_sha256_stdin()
{
  if command -v shasum >/dev/null 2>&1
  then
    shasum -a 256 | awk '{print $1}'
  elif command -v sha256sum >/dev/null 2>&1
  then
    sha256sum | awk '{print $1}'
  else
    printf 'dafny-audit: sha256 failed: neither shasum nor sha256sum is on PATH. Recovery: install coreutils or macOS shasum.\n' >&2
    return 1
  fi
}

static_scan_dfy()
{
  local target="${1}"
  awk '
  function strip_comments_and_strings(line,    i, n, ch, nxt, out) {
    n = length(line)
    out = ""
    i = 1
    while (i <= n) {
      ch = substr(line, i, 1)
      nxt = (i < n) ? substr(line, i + 1, 1) : ""
      if (in_block_comment) {
        if (ch == "*" && nxt == "/") {
          in_block_comment = 0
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
        if (ch == "/" && nxt == "/") {
          break
        } else if (ch == "/" && nxt == "*") {
          in_block_comment = 1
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
    return out
  }

  function flush_pending(reason) {
    if (pending_decl != "") {
      printf "bodyless_decl:line %d:%s (%s)\n", pending_line, pending_decl, reason
      pending_decl = ""
      pending_line = 0
    }
  }

  BEGIN {
    in_block_comment = 0
    in_string = 0
    depth = 0
    pending_decl = ""
    pending_line = 0
    pending_container = ""
  }

  {
    clean = strip_comments_and_strings($0)

    if (clean ~ /\{[[:space:]]*:verify[[:space:]]+false[[:space:]]*\}/) {
      printf "verify_false:line %d:{:verify false} disables SMT verification\n", NR
    }
    if (clean ~ /\{[[:space:]]*:axiom[[:space:]]*\}/) {
      printf "axiom_attr:line %d:{:axiom} introduces an unproven trust assumption\n", NR
    }
    if (clean ~ /\{[[:space:]]*:extern([[:space:]]|\}|\()/) {
      printf "extern_attr:line %d:{:extern} introduces an unverified external contract\n", NR
    }
    if (clean ~ /(^|[^A-Za-z0-9_])assume([^A-Za-z0-9_]|$)/) {
      printf "assume_stmt:line %d:assume statement bypasses proof obligations\n", NR
    }
    if (clean ~ /(^|[^A-Za-z0-9_])decreases[[:space:]]+\*/) {
      printf "decreases_star:line %d:decreases * disables termination checking\n", NR
    }

    # Normalize legacy "function method" / "predicate method" before structural scan.
    norm = clean
    gsub(/function[[:space:]]+method/, "function", norm)
    gsub(/predicate[[:space:]]+method/, "predicate", norm)
    gsub(/twostate[[:space:]]+lemma/, "lemma", norm)
    gsub(/least[[:space:]]+lemma/, "lemma", norm)
    gsub(/greatest[[:space:]]+lemma/, "lemma", norm)
    gsub(/twostate[[:space:]]+function/, "function", norm)
    gsub(/twostate[[:space:]]+predicate/, "predicate", norm)
    gsub(/ghost[[:space:]]+method/, "method", norm)
    gsub(/ghost[[:space:]]+function/, "function", norm)
    gsub(/ghost[[:space:]]+predicate/, "predicate", norm)
    gsub(/static[[:space:]]+/, "", norm)
    gsub(/\{:[^{}]*\}/, " ", norm)

    # Scan character-by-character / token-by-token for structural declarations and braces.
    n = length(norm)
    i = 1
    while (i <= n) {
      ch = substr(norm, i, 1)
      if (ch == "{") {
        depth++
        if (pending_decl != "") {
          kind[depth] = "body"
          pending_decl = ""
          pending_line = 0
        } else if (pending_container != "") {
          kind[depth] = pending_container
          pending_container = ""
        } else {
          kind[depth] = (depth > 1 && kind[depth - 1] == "body") ? "body" : "block"
        }
        i++
      } else if (ch == "}") {
        if (pending_decl != "") {
          flush_pending("closed enclosing scope without body")
        }
        if (depth > 0) {
          delete kind[depth]
          depth--
        }
        i++
      } else if (ch ~ /[A-Za-z_]/) {
        tok = ""
        while (i <= n && substr(norm, i, 1) ~ /[A-Za-z0-9_]/) {
          tok = tok substr(norm, i, 1)
          i++
        }
        in_body = 0
        in_trait = 0
        for (d = 1; d <= depth; d++) {
          if (kind[d] == "body") { in_body = 1 }
          if (kind[d] == "trait") { in_trait = 1 }
        }
        if (!in_body && !in_trait) {
          if (tok == "trait") {
            flush_pending("followed by trait")
            pending_container = "trait"
          } else if (tok == "module" || tok == "class" || tok == "datatype" || tok == "codatatype") {
            flush_pending("followed by " tok)
            pending_container = "container"
          } else if (tok == "method" || tok == "lemma" || tok == "function" || tok == "predicate") {
            flush_pending("followed by " tok)
            pending_decl = tok " declaration has no body"
            pending_line = NR
            pending_container = ""
          } else if (tok == "const" || tok == "type" || tok == "newtype" || tok == "import" || tok == "include") {
            flush_pending("followed by " tok)
          }
        }
      } else {
        i++
      }
    }
  }

  END {
    flush_pending("reached end of file without body")
  }
  ' "${target}"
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

discover_dafny_grammar_lib()
{
  local prefix="" dir="" cand=""
  local -a dirs=()
  if [[ -n "${HOMEBREW_PREFIX:-}" ]]
  then
    dirs+=("${HOMEBREW_PREFIX%/}/opt/tree-sitter-dafny/lib")
  fi
  if command -v brew >/dev/null 2>&1
  then
    prefix="$(brew --prefix 2>/dev/null || true)"
    if [[ -n "${prefix}" ]]
    then
      dirs+=("${prefix}/opt/tree-sitter-dafny/lib")
    fi
  fi
  dirs+=(
    "/opt/homebrew/opt/tree-sitter-dafny/lib"
    "/usr/local/opt/tree-sitter-dafny/lib"
  )
  for dir in "${dirs[@]}"
  do
    for cand in "${dir}/libtree-sitter-dafny.dylib" "${dir}/libtree-sitter-dafny.so"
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
      printf '  dafny:\n'
      printf '    libraryPath: "%s"\n' "${grammar_lib}"
      printf '    languageSymbol: tree_sitter_dafny\n'
      printf '    extensions:\n'
      printf '      - dfy\n'
      printf '    expandoChar: "_"\n'
    fi
  } >"${out_cfg}"
}

main()
{
  local target_file=""
  local frozen_spec=""
  local expected_sha=""
  local spec_lines=""
  local dafny_bin=""
  local solver_path=""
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
          printf 'dafny-audit: parse_args failed: --file requires a path. Recovery: pass --file path/to/Proof.dfy.\n' >&2
          exit "${EX_USAGE}"
        fi
        target_file="${2}"
        shift 2
        ;;
      --frozen-spec)
        if (($# < 2))
        then
          printf 'dafny-audit: parse_args failed: --frozen-spec requires a path. Recovery: pass --frozen-spec path/to/Spec.dfy.\n' >&2
          exit "${EX_USAGE}"
        fi
        frozen_spec="${2}"
        shift 2
        ;;
      --spec-sha256)
        if (($# < 2))
        then
          printf 'dafny-audit: parse_args failed: --spec-sha256 requires a 64-hex digest. Recovery: pass --spec-sha256 <hex> --spec-lines <N>.\n' >&2
          exit "${EX_USAGE}"
        fi
        expected_sha="$(printf '%s' "${2}" | tr '[:upper:]' '[:lower:]')"
        shift 2
        ;;
      --spec-lines)
        if (($# < 2))
        then
          printf 'dafny-audit: parse_args failed: --spec-lines requires a positive integer.\n' >&2
          exit "${EX_USAGE}"
        fi
        spec_lines="${2}"
        shift 2
        ;;
      --dafny-bin)
        if (($# < 2))
        then
          printf 'dafny-audit: parse_args failed: --dafny-bin requires an executable path.\n' >&2
          exit "${EX_USAGE}"
        fi
        dafny_bin="${2}"
        shift 2
        ;;
      --solver-path)
        if (($# < 2))
        then
          printf 'dafny-audit: parse_args failed: --solver-path requires a path.\n' >&2
          exit "${EX_USAGE}"
        fi
        solver_path="${2}"
        shift 2
        ;;
      --structural)
        structural_mode=1
        shift
        ;;
      --ast-grep-config)
        if (($# < 2))
        then
          printf 'dafny-audit: parse_args failed: --ast-grep-config requires a sgconfig.yml path.\n' >&2
          exit "${EX_USAGE}"
        fi
        ast_grep_config="${2}"
        structural_mode=1
        shift 2
        ;;
      --ast-grep-bin)
        if (($# < 2))
        then
          printf 'dafny-audit: parse_args failed: --ast-grep-bin requires an executable path.\n' >&2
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
        printf 'dafny-audit: parse_args failed: unknown argument "%s". Recovery: run dafny-audit.sh --help.\n' "${1}" >&2
        exit "${EX_USAGE}"
        ;;
    esac
  done

  if [[ -z "${target_file}" ]]
  then
    printf 'dafny-audit: validate_args failed: --file is required. Recovery: run dafny-audit.sh --file path/to/Proof.dfy.\n' >&2
    exit "${EX_USAGE}"
  fi
  if [[ ! -f "${target_file}" || ! -r "${target_file}" ]]
  then
    printf 'dafny-audit: read_target failed: "%s" does not exist or is unreadable. Recovery: check the file path and permissions.\n' "${target_file}" >&2
    exit "${EX_USAGE}"
  fi

  if [[ -n "${frozen_spec}" && (-n "${expected_sha}" || -n "${spec_lines}") ]]
  then
    printf 'dafny-audit: validate_args failed: use either --frozen-spec or --spec-sha256/--spec-lines, not both.\n' >&2
    exit "${EX_USAGE}"
  fi
  if [[ -n "${expected_sha}" || -n "${spec_lines}" ]]
  then
    if [[ ! "${expected_sha}" =~ ^[0-9a-f]{64}$ || ! "${spec_lines}" =~ ^[1-9][0-9]*$ ]]
    then
      printf 'dafny-audit: validate_args failed: --spec-sha256 requires 64 hex chars and --spec-lines requires a positive integer.\n' >&2
      exit "${EX_USAGE}"
    fi
  fi
  if [[ -n "${frozen_spec}" && (! -f "${frozen_spec}" || ! -r "${frozen_spec}") ]]
  then
    printf 'dafny-audit: read_frozen_spec failed: "%s" does not exist or is unreadable.\n' "${frozen_spec}" >&2
    exit "${EX_USAGE}"
  fi

  if [[ -z "${ast_grep_config}" && -n "${FORMAL_AST_GREP_CONFIG:-}" ]]
  then
    ast_grep_config="${FORMAL_AST_GREP_CONFIG}"
    structural_mode=1
  fi
  if [[ -n "${ast_grep_config}" && (! -f "${ast_grep_config}" || ! -r "${ast_grep_config}") ]]
  then
    printf 'dafny-audit: read_ast_grep_config failed: "%s" does not exist or is unreadable.\n' "${ast_grep_config}" >&2
    exit "${EX_USAGE}"
  fi

  local rules_dir="${SCRIPT_DIR}/../assets/ast-grep-rules"
  local resolved_grammar_cfg=""
  local resolved_grammar_lib=""
  if ((structural_mode == 1))
  then
    if [[ ! -d "${rules_dir}" ]]
    then
      printf 'dafny-audit: locate_rules failed: bundled rules directory missing at "%s".\n' "${rules_dir}" >&2
      exit "${EX_UNAVAILABLE}"
    fi
    if [[ -z "${ast_grep_bin}" ]]
    then
      ast_grep_bin="$(command -v ast-grep 2>/dev/null || true)"
    fi
    if [[ -z "${ast_grep_bin}" || ! -x "${ast_grep_bin}" ]]
    then
      printf 'dafny-audit: locate_ast_grep failed: ast-grep executable not found. Recovery: install artagon/aitools/ast-grep-valhalla or pass --ast-grep-bin.\n' >&2
      exit "${EX_UNAVAILABLE}"
    fi
    if ! command -v jq >/dev/null 2>&1
    then
      printf 'dafny-audit: locate_jq failed: jq is required for --structural output parsing. Recovery: install jq.\n' >&2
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
      printf 'dafny-audit: read_ast_grep_config failed: resolved grammar config "%s" is unreadable.\n' "${resolved_grammar_cfg}" >&2
      exit "${EX_UNAVAILABLE}"
    fi
    if [[ -z "${resolved_grammar_cfg}" ]]
    then
      resolved_grammar_lib="$(discover_dafny_grammar_lib)"
    fi
    if [[ -z "${resolved_grammar_cfg}" && -z "${resolved_grammar_lib}" ]]
    then
      printf 'dafny-audit: locate_grammar failed: tree-sitter-dafny grammar not found. Recovery: pass --ast-grep-config, set FORMAL_AST_GREP_CONFIG, enter a formal-nix shell, or install artagon/formal/tree-sitter-dafny.\n' >&2
      exit "${EX_UNAVAILABLE}"
    fi
    if [[ -n "${resolved_grammar_cfg}" ]]
    then
      local custom_block=""
      custom_block="$(extract_custom_languages_block "${resolved_grammar_cfg}")"
      if [[ -z "${custom_block}" ]]
      then
        printf 'dafny-audit: validate_ast_grep_config failed: "%s" has no customLanguages block.\n' "${resolved_grammar_cfg}" >&2
        exit "${EX_USAGE}"
      fi
    fi
  fi

  if [[ -z "${dafny_bin}" ]]
  then
    dafny_bin="$(command -v dafny 2>/dev/null || true)"
  fi
  if [[ -z "${dafny_bin}" || ! -x "${dafny_bin}" ]]
  then
    printf 'dafny-audit: locate_dafny failed: dafny executable not found. Recovery: install artagon/formal/dafny or pass --dafny-bin.\n' >&2
    exit "${EX_UNAVAILABLE}"
  fi

  local -a failures=()

  # Gate 1: Static/structural anti-cheat scan.
  local -a static_findings=()
  local scan_out="" line=""
  scan_out="$(static_scan_dfy "${target_file}")"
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

  # Gate 2: Optional structural ast-grep anti-cheat scan (explicit --custom-languages allow).
  local structural_status="skipped"
  local -a structural_findings=()
  if ((structural_mode == 1))
  then
    WORK_TMP="$(mktemp -d "${TMPDIR:-/tmp}/dafny-audit.XXXXXX")"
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

  # Gate 2: Optional frozen specification-header SHA-256 check.
  local spec_status="skipped"
  local actual_sha=""
  if [[ -n "${frozen_spec}" ]]
  then
    spec_lines="$(wc -l <"${frozen_spec}" | tr -d '[:space:]')"
    expected_sha="$(compute_sha256_stdin <"${frozen_spec}")"
  fi
  if [[ -n "${expected_sha}" && -n "${spec_lines}" ]]
  then
    if ((spec_lines == 0))
    then
      spec_status="fail"
      failures+=("frozen spec header is empty")
    else
      actual_sha="$(head -n "${spec_lines}" "${target_file}" | compute_sha256_stdin)"
      if [[ "${actual_sha}" == "${expected_sha}" ]]
      then
        spec_status="pass"
      else
        spec_status="fail"
        failures+=("spec header SHA-256 mismatch (expected ${expected_sha}, got ${actual_sha})")
      fi
    fi
  fi

  # Gate 3: Separate `dafny verify` execution.
  local -a verify_cmd=("${dafny_bin}" verify)
  if [[ -n "${solver_path}" ]]
  then
    verify_cmd+=(--solver-path "${solver_path}")
  fi
  verify_cmd+=("${target_file}")

  local verify_out="" verify_rc=0 verify_status="pass"
  verify_out="$("${verify_cmd[@]}" 2>&1)" || verify_rc=$?
  if ((verify_rc != 0))
  then
    verify_status="fail"
    failures+=("dafny verify exited with code ${verify_rc}")
  elif grep -Eq '([1-9][0-9]* errors|did not attempt verification)' <<<"${verify_out}"
  then
    verify_status="fail"
    failures+=("dafny verify output reported verification errors or skipped verification")
  fi

  # Gate 4: Separate `dafny audit` execution.
  local audit_out="" audit_rc=0 audit_status="pass"
  audit_out="$("${dafny_bin}" audit "${target_file}" 2>&1)" || audit_rc=$?
  if ((audit_rc != 0))
  then
    audit_status="fail"
    failures+=("dafny audit exited with code ${audit_rc}")
  elif grep -Eq 'completed with [1-9][0-9]* findings' <<<"${audit_out}"
  then
    audit_status="fail"
    failures+=("dafny audit reported non-zero assumption findings")
  elif ! grep -Eq 'completed with 0 findings' <<<"${audit_out}"
  then
    audit_status="fail"
    failures+=("dafny audit output did not confirm 0 findings")
  fi

  local overall="pass"
  if ((${#failures[@]} > 0))
  then
    overall="fail"
  fi

  if ((json_mode == 1))
  then
    local static_json="[]" structural_json="[]" failures_json="[]"
    if ((${#static_findings[@]} > 0))
    then
      static_json="$(json_array "${static_findings[@]}")"
    fi
    if ((${#structural_findings[@]} > 0))
    then
      structural_json="$(json_array "${structural_findings[@]}")"
    fi
    if ((${#failures[@]} > 0))
    then
      failures_json="$(json_array "${failures[@]}")"
    fi
    printf '{\n'
    printf '  "tool": "dafny-audit",\n'
    printf '  "mutations": "none",\n'
    printf '  "file": "%s",\n' "$(json_escape "${target_file}")"
    printf '  "verdict": "%s",\n' "${overall}"
    printf '  "checks": {\n'
    printf '    "static_anti_cheat": { "status": "%s", "findings": %s },\n' "${static_status}" "${static_json}"
    printf '    "structural_ast_grep": { "status": "%s", "findings": %s },\n' "${structural_status}" "${structural_json}"
    printf '    "spec_header": { "status": "%s", "expected_sha256": "%s", "actual_sha256": "%s" },\n' \
      "${spec_status}" "$(json_escape "${expected_sha}")" "$(json_escape "${actual_sha}")"
    printf '    "dafny_verify": { "status": "%s", "exit_code": %d },\n' "${verify_status}" "${verify_rc}"
    printf '    "dafny_audit": { "status": "%s", "exit_code": %d }\n' "${audit_status}" "${audit_rc}"
    printf '  },\n'
    printf '  "failures": %s\n' "${failures_json}"
    printf '}\n'
  else
    printf 'dafny-audit verdict=%s mutations=none file=%s\n' "${overall}" "${target_file}"
    printf '  static_anti_cheat=%s (%d finding(s))\n' "${static_status}" "${#static_findings[@]}"
    printf '  structural_ast_grep=%s (%d finding(s))\n' "${structural_status}" "${#structural_findings[@]}"
    printf '  spec_header=%s\n' "${spec_status}"
    printf '  dafny_verify=%s (exit=%d)\n' "${verify_status}" "${verify_rc}"
    printf '  dafny_audit=%s (exit=%d)\n' "${audit_status}" "${audit_rc}"
    if ((${#static_findings[@]} > 0))
    then
      local f=""
      for f in "${static_findings[@]}"
      do
        printf '  finding: %s\n' "${f}"
      done
    fi
    if ((${#structural_findings[@]} > 0))
    then
      local sf=""
      for sf in "${structural_findings[@]}"
      do
        printf '  structural_finding: %s\n' "${sf}"
      done
    fi
    if ((${#failures[@]} > 0))
    then
      local fail_msg=""
      for fail_msg in "${failures[@]}"
      do
        printf '  failure: %s\n' "${fail_msg}" >&2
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
