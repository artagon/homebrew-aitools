#!/bin/bash
# run-ast-grep-tests.sh — Bash 3.2/5+ runner for formal ast-grep anti-cheat rule packs.
#
# Resolves Tree-sitter grammars via FORMAL_AST_GREP_CONFIG, `formal-ast-grep-config`,
# or Homebrew `opt/tree-sitter-*/lib`, renders an ephemeral sgconfig.yml inside
# mktemp -d (EXIT trap cleanup), verifies fail-closed rejection when
# `--custom-languages allow` is omitted, runs `ast-grep test --custom-languages allow`
# against the bundled rules + rule tests inside an isolated HOME (asserting zero
# HOME mutations), and optionally verifies clean/dirty fixture scans.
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
Usage: run-ast-grep-tests.sh --rules-dir DIR --tests-dir DIR --languages CSV [OPTIONS]

Options:
  --rules-dir DIR       Directory containing ast-grep YAML rules (required)
  --tests-dir DIR       Directory containing ast-grep rule test YAML files (required)
  --languages CSV       Comma-separated formal language keys (dafny,lean,tlaplus,tlapluscfg,quint)
  --scan-clean FILE     Assert ast-grep scan reports 0 findings on FILE (repeatable)
  --scan-dirty FILE     Assert ast-grep scan reports >=1 findings on FILE (repeatable)
  --require-grammars    Exit 69 instead of skipping when ast-grep or grammars are absent
  -h, --help            Show this help and exit 0
EOF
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

discover_opt_grammar_lib()
{
  local formula_name="${1}"
  local prefix="" dir="" cand=""
  local -a dirs=()

  if [[ -n "${HOMEBREW_PREFIX:-}" ]]
  then
    dirs+=("${HOMEBREW_PREFIX%/}/opt/${formula_name}/lib")
  fi
  if command -v brew >/dev/null 2>&1
  then
    prefix="$(brew --prefix 2>/dev/null || true)"
    if [[ -n "${prefix}" ]]
    then
      dirs+=("${prefix}/opt/${formula_name}/lib")
    fi
  fi
  dirs+=(
    "/opt/homebrew/opt/${formula_name}/lib"
    "/usr/local/opt/${formula_name}/lib"
  )

  for dir in "${dirs[@]}"
  do
    for cand in "${dir}/lib${formula_name}.dylib" "${dir}/lib${formula_name}.so"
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

emit_homebrew_custom_languages()
{
  local csv="${1}"
  local out_file="${2}"
  local rest="${csv},"
  local lang="" formula="" sym="" lib_path=""
  local -a entries=()

  while [[ -n "${rest}" ]]
  do
    lang="${rest%%,*}"
    rest="${rest#*,}"
    [[ -n "${lang}" ]] || continue
    case "${lang}" in
      dafny)
        formula="tree-sitter-dafny"
        sym="tree_sitter_dafny"
        ;;
      lean)
        formula="tree-sitter-lean"
        sym="tree_sitter_lean"
        ;;
      tlaplus)
        formula="tree-sitter-tlaplus"
        sym="tree_sitter_tlaplus"
        ;;
      tlapluscfg)
        formula="tree-sitter-tlaplus-cfg"
        sym="tree_sitter_tlaplus_cfg"
        ;;
      quint)
        formula="tree-sitter-quint"
        sym="tree_sitter_quint"
        ;;
      *)
        printf 'run-ast-grep-tests: unsupported formal language key "%s"\n' "${lang}" >&2
        return 1
        ;;
    esac
    lib_path="$(discover_opt_grammar_lib "${formula}")"
    if [[ -z "${lib_path}" ]]
    then
      return 1
    fi
    entries+=("${lang}|${sym}|${lib_path}")
  done

  if ((${#entries[@]} == 0))
  then
    return 1
  fi

  {
    printf 'customLanguages:\n'
    local entry=""
    for entry in "${entries[@]}"
    do
      lang="${entry%%|*}"
      local tail_part="${entry#*|}"
      sym="${tail_part%%|*}"
      lib_path="${tail_part#*|}"
      printf '  %s:\n' "${lang}"
      printf '    libraryPath: "%s"\n' "${lib_path}"
      printf '    languageSymbol: %s\n' "${sym}"
      printf '    extensions:\n'
      case "${lang}" in
        dafny) printf '      - dfy\n' ;;
        lean) printf '      - lean\n' ;;
        tlaplus) printf '      - tla\n' ;;
        tlapluscfg) printf '      - cfg\n' ;;
        quint)
          printf '      - qnt\n'
          printf '      - quint\n'
          ;;
        *) ;;
      esac
      printf '    expandoChar: "_"\n'
    done
  } >"${out_file}"
  return 0
}

main()
{
  local rules_dir=""
  local tests_dir=""
  local languages_csv=""
  local require_grammars=0
  local -a clean_files=()
  local -a dirty_files=()

  while (($# > 0))
  do
    case "${1}" in
      --rules-dir)
        (($# >= 2)) || {
          printf 'run-ast-grep-tests: --rules-dir requires a directory path.\n' >&2
          exit "${EX_USAGE}"
        }
        rules_dir="${2}"
        shift 2
        ;;
      --tests-dir)
        (($# >= 2)) || {
          printf 'run-ast-grep-tests: --tests-dir requires a directory path.\n' >&2
          exit "${EX_USAGE}"
        }
        tests_dir="${2}"
        shift 2
        ;;
      --languages)
        (($# >= 2)) || {
          printf 'run-ast-grep-tests: --languages requires a comma-separated list.\n' >&2
          exit "${EX_USAGE}"
        }
        languages_csv="${2}"
        shift 2
        ;;
      --scan-clean)
        (($# >= 2)) || {
          printf 'run-ast-grep-tests: --scan-clean requires a file path.\n' >&2
          exit "${EX_USAGE}"
        }
        clean_files+=("${2}")
        shift 2
        ;;
      --scan-dirty)
        (($# >= 2)) || {
          printf 'run-ast-grep-tests: --scan-dirty requires a file path.\n' >&2
          exit "${EX_USAGE}"
        }
        dirty_files+=("${2}")
        shift 2
        ;;
      --require-grammars)
        require_grammars=1
        shift
        ;;
      -h | --help)
        usage
        exit 0
        ;;
      *)
        printf 'run-ast-grep-tests: unknown argument "%s".\n' "${1}" >&2
        exit "${EX_USAGE}"
        ;;
    esac
  done

  if [[ -z "${rules_dir}" || -z "${tests_dir}" || -z "${languages_csv}" ]]
  then
    printf 'run-ast-grep-tests: --rules-dir, --tests-dir, and --languages are required.\n' >&2
    exit "${EX_USAGE}"
  fi
  if [[ ! -d "${rules_dir}" || ! -d "${tests_dir}" ]]
  then
    printf 'run-ast-grep-tests: rules or tests directory does not exist.\n' >&2
    exit "${EX_USAGE}"
  fi

  local ast_grep_bin=""
  ast_grep_bin="$(command -v ast-grep 2>/dev/null || true)"
  if [[ -z "${ast_grep_bin}" || ! -x "${ast_grep_bin}" ]]
  then
    if ((require_grammars == 1))
    then
      printf 'FAIL: ast-grep executable not found on PATH.\n' >&2
      exit "${EX_UNAVAILABLE}"
    fi
    printf 'SKIP: ast-grep structural rule tests skipped (ast-grep unavailable)\n'
    exit 0
  fi

  local tmp_base="${TMPDIR:-/tmp}"
  tmp_base="${tmp_base%/}"
  WORK_TMP="$(mktemp -d "${tmp_base}/ast-grep-formal-tests.XXXXXX")"
  local iso_home="${WORK_TMP}/home"
  local custom_langs_file="${WORK_TMP}/custom-languages.yml"
  mkdir -p "${iso_home}"

  local resolved_cfg=""
  if [[ -n "${FORMAL_AST_GREP_CONFIG:-}" ]]
  then
    if [[ ! -f "${FORMAL_AST_GREP_CONFIG}" || ! -r "${FORMAL_AST_GREP_CONFIG}" ]]
    then
      printf 'FAIL: FORMAL_AST_GREP_CONFIG="%s" is missing or unreadable.\n' "${FORMAL_AST_GREP_CONFIG}" >&2
      exit "${EX_USAGE}"
    fi
    resolved_cfg="${FORMAL_AST_GREP_CONFIG}"
  elif command -v formal-ast-grep-config >/dev/null 2>&1
  then
    resolved_cfg="$(formal-ast-grep-config --path 2>/dev/null || true)"
  fi

  if [[ -n "${resolved_cfg}" && -f "${resolved_cfg}" && -r "${resolved_cfg}" ]]
  then
    extract_custom_languages_block "${resolved_cfg}" >"${custom_langs_file}"
    if [[ ! -s "${custom_langs_file}" ]]
    then
      printf 'FAIL: grammar config "%s" contains no customLanguages block.\n' "${resolved_cfg}" >&2
      exit "${EX_FAIL}"
    fi
  else
    if ! emit_homebrew_custom_languages "${languages_csv}" "${custom_langs_file}"
    then
      if ((require_grammars == 1))
      then
        printf 'FAIL: required Tree-sitter grammars unavailable for languages: %s\n' "${languages_csv}" >&2
        exit "${EX_UNAVAILABLE}"
      fi
      printf 'SKIP: ast-grep structural rule tests skipped (grammars unavailable for: %s)\n' "${languages_csv}"
      exit 0
    fi
  fi

  local abs_rules="" abs_tests=""
  abs_rules="$(cd "${rules_dir}" && pwd -P)"
  abs_tests="$(cd "${tests_dir}" && pwd -P)"

  local sg_cfg="${WORK_TMP}/sgconfig.yml"
  {
    printf 'ruleDirs:\n'
    printf '  - "%s"\n' "${abs_rules}"
    printf 'testConfigs:\n'
    printf '  - testDir: "%s"\n' "${abs_tests}"
    cat "${custom_langs_file}"
  } >"${sg_cfg}"

  # 1. Fail-closed check: ast-grep MUST reject custom languages without `--custom-languages allow`.
  if HOME="${iso_home}" "${ast_grep_bin}" test --config "${sg_cfg}" >/dev/null 2>&1
  then
    printf 'FAIL: ast-grep test unexpectedly accepted customLanguages without --custom-languages allow\n' >&2
    exit "${EX_FAIL}"
  fi
  printf 'PASS: ast-grep fails closed without --custom-languages allow (%s)\n' "${languages_csv}"

  # 2. Execute full positive/negative + snapshot rule-test suite with explicit opt-in.
  if ! HOME="${iso_home}" "${ast_grep_bin}" test --config "${sg_cfg}" --custom-languages allow
  then
    printf 'FAIL: ast-grep test failed for %s\n' "${languages_csv}" >&2
    exit "${EX_FAIL}"
  fi

  # 3. Verify zero mutations to isolated HOME (never auto-trust).
  local home_entries=""
  home_entries="$(find "${iso_home}" -mindepth 1 | sort)"
  if [[ -n "${home_entries}" ]]
  then
    printf 'FAIL: ast-grep unexpectedly wrote state to HOME: %s\n' "${home_entries}" >&2
    exit "${EX_FAIL}"
  fi
  printf 'PASS: ast-grep rule tests passed with --custom-languages allow and zero HOME writes (%s)\n' "${languages_csv}"

  # 4. Optional fixture scan assertions (clean=0 findings, dirty>=1 findings).
  local f="" scan_out="" scan_rc=0
  if ((${#clean_files[@]} > 0))
  then
    for f in "${clean_files[@]}"
    do
      scan_rc=0
      scan_out="$(HOME="${iso_home}" "${ast_grep_bin}" scan --config "${sg_cfg}" --custom-languages allow --json=compact "${f}" 2>/dev/null)" || scan_rc=$?
      if ((scan_rc != 0)) || ! jq -e 'type == "array" and length == 0' <<<"${scan_out}" >/dev/null 2>&1
      then
        printf 'FAIL: expected 0 structural findings on clean fixture %s (rc=%d): %s\n' "${f}" "${scan_rc}" "${scan_out}" >&2
        exit "${EX_FAIL}"
      fi
      printf 'PASS: ast-grep clean fixture produced 0 findings (%s)\n' "$(basename "${f}")"
    done
  fi

  if ((${#dirty_files[@]} > 0))
  then
    for f in "${dirty_files[@]}"
    do
      scan_rc=0
      scan_out="$(HOME="${iso_home}" "${ast_grep_bin}" scan --config "${sg_cfg}" --custom-languages allow --json=compact "${f}" 2>/dev/null)" || scan_rc=$?
      if ((scan_rc == 0)) || ! jq -e 'type == "array" and length >= 1' <<<"${scan_out}" >/dev/null 2>&1
      then
        printf 'FAIL: expected >=1 structural findings on dirty fixture %s (rc=%d): %s\n' "${f}" "${scan_rc}" "${scan_out}" >&2
        exit "${EX_FAIL}"
      fi
      printf 'PASS: ast-grep dirty fixture caught structurally (%s)\n' "$(basename "${f}")"
    done
  fi
}

main "$@"
