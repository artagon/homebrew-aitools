#!/bin/bash
# ast-grep-doctor.sh [PROJECT_ROOT] — read-only health report for ast-grep.
#
# Prints one JSON object: the active ast-grep and its version, every other
# ast-grep or sg on PATH, shadowed Homebrew kegs, which Java grammar the active
# binary uses (valhalla or stock), whether PROJECT_ROOT/sgconfig.yml loads,
# and optional MCP readiness (managed ast-grep-mcp-server + mcp-proxy, or uvx
# fallback).
#
# Exit codes: 0 active binary runs; 69 no ast-grep or jq runs; 64 bad usage.
# Target contract: macOS /bin/bash 3.2+; modifies zero files.
set -euo pipefail

readonly AST_GREP_DOCTOR_EX_USAGE=64
readonly AST_GREP_DOCTOR_EX_UNAVAILABLE=69
readonly AST_GREP_DOCTOR_INSTALL="brew install artagon/aitools/ast-grep-valhalla"
readonly AST_GREP_DOCTOR_VALHALLA_PROBE="value record P(int x) {}"

ast_grep_doctor_usage()
{
  sed -n '2,10p' "${BASH_SOURCE[0]}" | sed 's/^# \{0,1\}//'
}

ast_grep_doctor_physical()
{
  local path="$1"
  local link=""
  local dir_phys=""
  local n=0
  while [[ -L "${path}" ]] && ((n < 40))
  do
    link="$(readlink "${path}")" || break
    case "${link}" in
      /*)
        path="${link}"
        ;;
      *)
        path="${path%/*}/${link}"
        ;;
    esac
    n=$((n + 1))
  done
  if [[ -d "${path%/*}" ]]
  then
    dir_phys="$(cd "${path%/*}" && pwd -P)"
    printf '%s/%s\n' "${dir_phys}" "${path##*/}"
  else
    printf '%s\n' "${path}"
  fi
}

ast_grep_doctor_others()
{
  local active="$1"
  local active_dir=""
  local rest_path="${PATH:-}:"
  local dir=""
  local name=""
  local candidate=""
  local real=""
  local seen=" "

  if [[ -n "${active}" ]]
  then
    active_dir="$(
      set -e
      ast_grep_doctor_physical "${active}"
    )"
    active_dir="${active_dir%/*}"
  fi

  while [[ -n "${rest_path}" ]]
  do
    dir="${rest_path%%:*}"
    rest_path="${rest_path#*:}"
    if [[ -z "${dir}" ]]
    then
      continue
    fi
    for name in ast-grep sg
    do
      candidate="${dir}/${name}"
      if [[ ! -x "${candidate}" || -d "${candidate}" || "${candidate}" == "${active}" ]]
      then
        continue
      fi
      if [[ -n "${active_dir}" ]]
      then
        real="$(
          set -e
          ast_grep_doctor_physical "${candidate}"
        )"
        if [[ "${real%/*}" == "${active_dir}" ]]
        then
          continue
        fi
      fi
      case "${seen}" in
        *" ${candidate} "*)
          continue
          ;;
        *)
          ;;
      esac
      seen="${seen}${candidate} "
      printf '%s\n' "${candidate}"
    done
  done
}

ast_grep_doctor_cellar()
{
  local cellar="${HOMEBREW_CELLAR:-}"
  if [[ -z "${cellar}" ]]
  then
    if [[ -n "${HOMEBREW_PREFIX:-}" ]]
    then
      cellar="${HOMEBREW_PREFIX}/Cellar"
    elif command -v brew >/dev/null 2>&1
    then
      cellar="$(brew --cellar 2>/dev/null)" || cellar=""
    fi
  fi
  if [[ -n "${cellar}" && -d "${cellar}" ]]
  then
    (cd "${cellar}" && pwd -P)
  fi
}

ast_grep_doctor_kegs()
{
  local cellar="$1"
  local formula=""
  local version_dir=""
  if [[ -z "${cellar}" ]]
  then
    return 0
  fi
  for formula in ast-grep ast-grep-valhalla
  do
    if [[ ! -d "${cellar}/${formula}" ]]
    then
      continue
    fi
    for version_dir in "${cellar}/${formula}"/*
    do
      if [[ -d "${version_dir}" ]]
      then
        printf '%s %s\n' "${formula}" "${version_dir##*/}"
      fi
    done
  done
}

ast_grep_doctor_main()
{
  local root="${1:-${PWD}}"
  local active=""
  local version=""
  local grammar="unknown"
  local config="null"
  local uvx="missing"
  local probe_rc=0
  local summary=""
  local err_line=""
  local others="[]"
  local kegs="[]"
  local others_raw=""
  local kegs_raw=""
  local line=""
  local keg_ver=""
  local cellar=""
  local active_real=""
  local keg_formula=""
  local keg_version=""
  local rest=""
  local cfg=""
  local managed="${MCP_AST_GREP_COMMAND:-}"
  local proxy="${MCP_PROXY_BIN:-}"
  local route="none"

  case "${root}" in
    -h | --help)
      ast_grep_doctor_usage
      return 0
      ;;
    -*)
      printf 'ast-grep-doctor: unknown option: %s\n' "${root}" >&2
      return "${AST_GREP_DOCTOR_EX_USAGE}"
      ;;
    *)
      ;;
  esac

  if (($# > 1))
  then
    printf '%s\n' "ast-grep-doctor: takes at most one PROJECT_ROOT" >&2
    return "${AST_GREP_DOCTOR_EX_USAGE}"
  fi

  if ! command -v jq >/dev/null 2>&1
  then
    printf '%s\n' "ast-grep-doctor: jq is required" >&2
    return "${AST_GREP_DOCTOR_EX_UNAVAILABLE}"
  fi

  if [[ ! -d "${root}" ]]
  then
    printf 'ast-grep-doctor: not a directory: %s\n' "${root}" >&2
    return "${AST_GREP_DOCTOR_EX_USAGE}"
  fi

  active="$(command -v ast-grep 2>/dev/null || true)"
  cellar="$(
    set -e
    ast_grep_doctor_cellar
  )"

  if [[ -n "${active}" && -n "${cellar}" ]]
  then
    active_real="$(
      set -e
      ast_grep_doctor_physical "${active}"
    )"
    case "${active_real}" in
      "${cellar}"/*/*/*)
        rest="${active_real#"${cellar}"/}"
        keg_formula="${rest%%/*}"
        rest="${rest#*/}"
        keg_version="${rest%%/*}"
        ;;
      *)
        ;;
    esac
  fi

  if [[ -n "${active}" ]]
  then
    # shellcheck disable=SC2312
    version="$("${active}" --version 2>/dev/null | sed -n 's/^ast-grep \([0-9][0-9.]*\).*/\1/p' | head -n 1)" || version=""
  fi

  others_raw="$(
    set -e
    ast_grep_doctor_others "${active}"
  )"
  while IFS= read -r line
  do
    if [[ -z "${line}" ]]
    then
      continue
    fi
    others="$(jq -c --arg p "${line}" '. + [$p]' <<<"${others}")"
  done <<<"${others_raw}"

  kegs_raw="$(
    set -e
    ast_grep_doctor_kegs "${cellar}"
  )"
  while IFS=' ' read -r line keg_ver
  do
    if [[ -z "${line}" ]]
    then
      continue
    fi
    kegs="$(jq -c --arg f "${line}" --arg v "${keg_ver}" '. + [{formula: $f, version: $v}]' <<<"${kegs}")"
  done <<<"${kegs_raw}"

  if [[ -z "${version}" ]]
  then
    jq -nc \
      --arg install "${AST_GREP_DOCTOR_INSTALL}" \
      --argjson others "${others}" \
      --argjson kegs "${kegs}" \
      '{active: null, others: $others, shadowed_kegs: $kegs, java_grammar: "unknown", sgconfig: null, mcp: null, fix: $install}'
    printf 'ast-grep-doctor: no working ast-grep on PATH; install it: %s\n' "${AST_GREP_DOCTOR_INSTALL}" >&2
    return "${AST_GREP_DOCTOR_EX_UNAVAILABLE}"
  fi

  probe_rc=0
  # shellcheck disable=SC2312
  printf '%s\n' "${AST_GREP_DOCTOR_VALHALLA_PROBE}" | "${active}" run -l java -k ERROR --stdin >/dev/null 2>&1 || probe_rc=$?
  case "${probe_rc}" in
    1)
      grammar="valhalla"
      ;;
    0)
      grammar="stock"
      ;;
    *)
      ;;
  esac

  if [[ -f "${root}/sgconfig.yml" ]]
  then
    cfg="sgconfig.yml"
  elif [[ -f "${root}/sgconfig.yaml" ]]
  then
    cfg="sgconfig.yaml"
  fi

  if [[ -n "${cfg}" ]]
  then
    if summary="$(cd "${root}" && "${active}" scan --config "${cfg}" --hint --inspect summary "${cfg}" 2>&1 >/dev/null)"
    then
      config="$(jq -nc \
        --arg path "${root}/${cfg}" \
        --arg s "${summary}" \
        '{path: $path, accepted: true, rules: (try ($s | capture("effectiveRuleCount=(?<n>[0-9]+)").n | tonumber) catch null)}')"
    else
      # shellcheck disable=SC2312
      err_line="$(printf '%s\n' "${summary}" | head -n 1 | cut -c1-200)"
      config="$(jq -nc \
        --arg path "${root}/${cfg}" \
        --arg e "${err_line}" \
        '{path: $path, accepted: false, error: $e}')"
    fi
  fi

  if command -v uvx >/dev/null 2>&1
  then
    uvx="present"
  fi

  if [[ -z "${managed}" || ! -x "${managed}" ]]
  then
    managed="$(command -v ast-grep-mcp-server 2>/dev/null || true)"
  fi
  if [[ -z "${proxy}" || ! -x "${proxy}" ]]
  then
    proxy="$(command -v mcp-proxy 2>/dev/null || true)"
  fi

  if [[ -n "${managed}" && -n "${proxy}" ]]
  then
    route="managed"
  elif [[ "${uvx}" == "present" ]]
  then
    route="fallback"
  fi

  jq -nc \
    --arg path "${active}" \
    --arg version "${version}" \
    --argjson others "${others}" \
    --argjson kegs "${kegs}" \
    --arg kf "${keg_formula}" \
    --arg kv "${keg_version}" \
    --arg grammar "${grammar}" \
    --argjson config "${config}" \
    --arg uvx "${uvx}" \
    --arg managed "${managed}" \
    --arg proxy "${proxy}" \
    --arg route "${route}" \
    '{active: {path: $path, version: $version},
      others: $others,
      shadowed_kegs: [$kegs[] | select(.formula != $kf or .version != $kv)],
      active_keg: (($kf | select(length > 0) | {formula: ., version: $kv}) // null),
      java_grammar: $grammar,
      sgconfig: $config,
      mcp: {route: $route,
        managed_server: (($managed | select(length > 0)) // null),
        proxy: (($proxy | select(length > 0)) // null),
        uvx: $uvx}}'
}

ast_grep_doctor_main "$@"
