#!/bin/bash
# tla-doctor.sh [--json] [--help] — passive read-only diagnostic for TLA+.
#
# Checks:
#   1. Native non-JVM tools: manyan, tla, tla-mcp, tlx, tlauc
#   2. Classic JVM/OCaml oracle tools: tlc, tlasany, apalache-mc, tlapm, tlapm-mcp
#   3. quint CLI and Apalache distribution path posture
#   4. ExecutionStatisticsCollector telemetry suppression (~/.tlaplus/esc.txt
#      and TLAPLUS_ENABLE_STATS) without writing any files
#
# Strictly read-only: zero file writes, zero network calls, zero installs/builds.
# Exit codes: 0 diagnostic completed; 64 bad usage. Bash 3.2+ compatible.
# shellcheck disable=SC2311,SC2312
set -euo pipefail

readonly EX_USAGE=64

usage()
{
  cat <<'EOF'
Usage: tla-doctor.sh [--json] [-h|--help]

Passive read-only environment audit for native and JVM TLA+ toolchains,
tla-mcp, tlapm-mcp, quint Apalache path posture, and telemetry suppression.
Writes zero files, makes zero network calls, and runs zero installs or builds.

Options:
  --json       Emit machine-readable JSON (default)
  -h, --help   Show this help and exit 0

Exit codes:
  0   Diagnostic completed cleanly (inspect JSON status field for readiness)
  64  Usage error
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

json_str_or_null()
{
  local s="${1}"
  if [[ -z "${s}" ]]
  then
    printf 'null'
  else
    printf '"%s"' "$(json_escape "${s}")"
  fi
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

trim_ws()
{
  local s="${1}"
  s="${s#"${s%%[![:space:]]*}"}"
  s="${s%"${s##*[![:space:]]}"}"
  printf '%s' "${s}"
}

probe_tool_path()
{
  command -v "${1}" 2>/dev/null || true
}

main()
{
  local arg=""
  for arg in "$@"
  do
    case "${arg}" in
      --json)
        ;;
      -h | --help)
        usage
        exit 0
        ;;
      *)
        printf 'tla-doctor: parse_args failed: unknown argument "%s". Recovery: run tla-doctor.sh --help.\n' "${arg}" >&2
        exit "${EX_USAGE}"
        ;;
    esac
  done

  local os_name="" arch_name=""
  os_name="$(uname -s 2>/dev/null || printf 'unknown')"
  arch_name="$(uname -m 2>/dev/null || printf 'unknown')"

  # Native tier
  local manyan_bin="" tla_bin="" tla_mcp_bin="" tlx_bin="" tlauc_bin=""
  local manyan_ok="false" tla_ok="false" tla_mcp_ok="false" tlx_ok="false" tlauc_ok="false"
  manyan_bin="$(probe_tool_path manyan)"
  [[ -n "${manyan_bin}" ]] && manyan_ok="true"
  tla_bin="$(probe_tool_path tla)"
  [[ -n "${tla_bin}" ]] && tla_ok="true"
  tla_mcp_bin="$(probe_tool_path tla-mcp)"
  [[ -n "${tla_mcp_bin}" ]] && tla_mcp_ok="true"
  tlx_bin="$(probe_tool_path tlx)"
  [[ -n "${tlx_bin}" ]] && tlx_ok="true"
  tlauc_bin="$(probe_tool_path tlauc)"
  [[ -n "${tlauc_bin}" ]] && tlauc_ok="true"

  # JVM / OCaml oracle tier
  local tlc_bin="" tlasany_bin="" apalache_bin="" tlapm_bin="" tlapm_mcp_bin=""
  local tlc_ok="false" tlasany_ok="false" apalache_ok="false" tlapm_ok="false" tlapm_mcp_ok="false"
  tlc_bin="$(probe_tool_path tlc)"
  [[ -n "${tlc_bin}" ]] && tlc_ok="true"
  tlasany_bin="$(probe_tool_path tlasany)"
  [[ -n "${tlasany_bin}" ]] && tlasany_ok="true"
  apalache_bin="$(probe_tool_path apalache-mc)"
  [[ -n "${apalache_bin}" ]] && apalache_ok="true"
  tlapm_bin="$(probe_tool_path tlapm)"
  [[ -n "${tlapm_bin}" ]] && tlapm_ok="true"
  tlapm_mcp_bin="$(probe_tool_path tlapm-mcp)"
  [[ -n "${tlapm_mcp_bin}" ]] && tlapm_mcp_ok="true"

  # Quint + Apalache path
  local quint_bin="" quint_ok="false" quint_home="${QUINT_HOME:-}" quint_apalache_path=""
  quint_bin="$(probe_tool_path quint)"
  if [[ -n "${quint_bin}" ]]
  then
    quint_ok="true"
    if [[ -n "${quint_home}" && -d "${quint_home}/apalache-dist" ]]
    then
      quint_apalache_path="${quint_home}/apalache-dist"
    elif [[ -n "${HOME:-}" && -d "${HOME}/.quint/apalache-dist" ]]
    then
      quint_apalache_path="${HOME}/.quint/apalache-dist"
    fi
  fi

  # Telemetry suppression status (strictly read-only check of ~/.tlaplus/esc.txt)
  local esc_file="" esc_exists="false" esc_suppressed="false" esc_line=""
  local tlaplus_enable_stats="${TLAPLUS_ENABLE_STATS:-}"
  if [[ -n "${HOME:-}" ]]
  then
    esc_file="${HOME%/}/.tlaplus/esc.txt"
    if [[ -f "${esc_file}" && -r "${esc_file}" ]]
    then
      esc_exists="true"
      IFS= read -r esc_line <"${esc_file}" || true
      esc_line="$(trim_ws "${esc_line%$'\r'}")"
      if [[ "${esc_line}" == "NO_STATISTICS" ]]
      then
        esc_suppressed="true"
      fi
    fi
  fi

  local any_checker=0
  if [[ "${manyan_ok}" == "true" || "${tla_ok}" == "true" || "${tlx_ok}" == "true" || "${tlc_ok}" == "true" || "${apalache_ok}" == "true" ]]
  then
    any_checker=1
  fi

  local -a warnings=()
  local status="ok"

  if ((any_checker == 0))
  then
    status="missing"
    warnings+=("No TLA+ checker found on PATH; install artagon/formal/manyan, artagon/formal/tla-rs, artagon/formal/tlaplus-tlx, or artagon/formal/tlaplus.")
  fi

  if [[ "${tla_mcp_ok}" != "true" ]]
  then
    if [[ "${status}" == "ok" ]]
    then
      status="degraded"
    fi
    warnings+=("tla-mcp not found on PATH; install artagon/formal/tla-rs for zero-network stdio MCP checking.")
  fi

  if [[ ( "${tlc_ok}" == "true" || "${apalache_ok}" == "true" ) && "${esc_suppressed}" != "true" ]]
  then
    if [[ "${status}" == "ok" ]]
    then
      status="degraded"
    fi
    warnings+=("User .tlaplus/esc.txt does not contain NO_STATISTICS; unpatched upstream JVM TLC/Apalache performs DNS/HTTP telemetry lookups unless built with Artagon default-off source patches.")
  fi

  if [[ "${tlaplus_enable_stats}" == "1" ]]
  then
    if [[ "${status}" == "ok" ]]
    then
      status="degraded"
    fi
    warnings+=("TLAPLUS_ENABLE_STATS=1 is set in the ambient environment.")
  fi

  if [[ "${quint_ok}" == "true" && -z "${quint_apalache_path}" ]]
  then
    warnings+=("quint is installed without a pre-staged local apalache-dist; quint verify may attempt on-demand Apalache downloads unless overridden.")
  fi

  local warnings_json="[]"
  if ((${#warnings[@]} > 0))
  then
    warnings_json="$(json_array "${warnings[@]}")"
  fi

  printf '{\n'
  printf '  "doctor": "tla-doctor",\n'
  printf '  "mutations": "none",\n'
  printf '  "status": "%s",\n' "$(json_escape "${status}")"
  printf '  "platform": { "os": "%s", "arch": "%s" },\n' "$(json_escape "${os_name}")" "$(json_escape "${arch_name}")"
  printf '  "native": {\n'
  printf '    "manyan": { "present": %s, "path": %s },\n' "${manyan_ok}" "$(json_str_or_null "${manyan_bin}")"
  printf '    "tla": { "present": %s, "path": %s },\n' "${tla_ok}" "$(json_str_or_null "${tla_bin}")"
  printf '    "tla_mcp": { "present": %s, "path": %s },\n' "${tla_mcp_ok}" "$(json_str_or_null "${tla_mcp_bin}")"
  printf '    "tlx": { "present": %s, "path": %s },\n' "${tlx_ok}" "$(json_str_or_null "${tlx_bin}")"
  printf '    "tlauc": { "present": %s, "path": %s }\n' "${tlauc_ok}" "$(json_str_or_null "${tlauc_bin}")"
  printf '  },\n'
  printf '  "jvm_and_proof": {\n'
  printf '    "tlc": { "present": %s, "path": %s },\n' "${tlc_ok}" "$(json_str_or_null "${tlc_bin}")"
  printf '    "tlasany": { "present": %s, "path": %s },\n' "${tlasany_ok}" "$(json_str_or_null "${tlasany_bin}")"
  printf '    "apalache_mc": { "present": %s, "path": %s },\n' "${apalache_ok}" "$(json_str_or_null "${apalache_bin}")"
  printf '    "tlapm": { "present": %s, "path": %s },\n' "${tlapm_ok}" "$(json_str_or_null "${tlapm_bin}")"
  printf '    "tlapm_mcp": { "present": %s, "path": %s }\n' "${tlapm_mcp_ok}" "$(json_str_or_null "${tlapm_mcp_bin}")"
  printf '  },\n'
  printf '  "quint": {\n'
  printf '    "present": %s,\n' "${quint_ok}"
  printf '    "path": %s,\n' "$(json_str_or_null "${quint_bin}")"
  printf '    "QUINT_HOME": %s,\n' "$(json_str_or_null "${quint_home}")"
  printf '    "apalache_dist_path": %s\n' "$(json_str_or_null "${quint_apalache_path}")"
  printf '  },\n'
  printf '  "telemetry": {\n'
  printf '    "esc_txt_exists": %s,\n' "${esc_exists}"
  printf '    "esc_txt_no_statistics": %s,\n' "${esc_suppressed}"
  printf '    "TLAPLUS_ENABLE_STATS": %s\n' "$(json_str_or_null "${tlaplus_enable_stats}")"
  printf '  },\n'
  printf '  "warnings": %s\n' "${warnings_json}"
  printf '}\n'
}

main "$@"
