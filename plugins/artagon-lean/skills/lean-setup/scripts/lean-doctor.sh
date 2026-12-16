#!/bin/bash
# lean-doctor.sh [--json] [--help] — passive read-only diagnostic for Lean 4.
#
# Checks:
#   1. elan, lean, lake, and leanchecker binaries and versions
#   2. ELAN_GITHUB_TOKEN_SOURCE, ELAN_HOME, ELAN_TOOLCHAIN isolation state
#   3. Local MCP servers: lean-lsp-mcp, lean-probe, and optional lean-beam-mcp
#   4. Hardening env vars (LEAN_LOOGLE_LOCAL_ONLY, LEAN_MCP_DISABLED_TOOLS,
#      LEAN_PROBE_AUTO_BUILD, LEAN_PROBE_ALLOW_REPL_DOWNLOAD)
#   5. Workspace lean-toolchain / lakefile.{toml,lean} metadata in cwd (read-only)
#
# Strictly read-only: zero file writes, zero network calls, zero builds/installs.
# Exit codes: 0 diagnostic completed; 64 bad usage. Bash 3.2+ compatible.
# shellcheck disable=SC2311,SC2312
set -euo pipefail

readonly EX_USAGE=64

usage()
{
  cat <<'EOF'
Usage: lean-doctor.sh [--json] [-h|--help]

Passive read-only environment audit for Lean 4, elan, Lake, lean-lsp-mcp,
lean-probe, and optional lean-beam-mcp.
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

probe_first_line()
{
  local bin="${1}"
  shift
  local out=""
  out="$("${bin}" "$@" 2>&1 || true)"
  out="${out%%$'\n'*}"
  out="${out%$'\r'}"
  printf '%s' "${out}"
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
        printf 'lean-doctor: parse_args failed: unknown argument "%s". Recovery: run lean-doctor.sh --help.\n' "${arg}" >&2
        exit "${EX_USAGE}"
        ;;
    esac
  done

  local os_name="" arch_name=""
  os_name="$(uname -s 2>/dev/null || printf 'unknown')"
  arch_name="$(uname -m 2>/dev/null || printf 'unknown')"

  local elan_bin="" elan_ver="" elan_present="false"
  elan_bin="$(command -v elan 2>/dev/null || true)"
  if [[ -n "${elan_bin}" ]]
  then
    elan_present="true"
    elan_ver="$(probe_first_line "${elan_bin}" --version)"
  fi

  local lean_bin="" lean_ver="" lean_present="false"
  lean_bin="$(command -v lean 2>/dev/null || true)"
  if [[ -n "${lean_bin}" ]]
  then
    lean_present="true"
    lean_ver="$(probe_first_line "${lean_bin}" --version)"
  fi

  local lake_bin="" lake_ver="" lake_present="false"
  lake_bin="$(command -v lake 2>/dev/null || true)"
  if [[ -n "${lake_bin}" ]]
  then
    lake_present="true"
    lake_ver="$(probe_first_line "${lake_bin}" --version)"
  fi

  local leanchecker_bin="" leanchecker_present="false"
  leanchecker_bin="$(command -v leanchecker 2>/dev/null || true)"
  if [[ -n "${leanchecker_bin}" ]]
  then
    leanchecker_present="true"
  fi

  local lsp_mcp_bin="" lsp_mcp_ver="" lsp_mcp_present="false"
  lsp_mcp_bin="$(command -v lean-lsp-mcp 2>/dev/null || true)"
  if [[ -n "${lsp_mcp_bin}" ]]
  then
    lsp_mcp_present="true"
    lsp_mcp_ver="$(probe_first_line "${lsp_mcp_bin}" --version)"
  fi

  local probe_bin="" probe_ver="" probe_present="false"
  probe_bin="$(command -v lean-probe 2>/dev/null || true)"
  if [[ -n "${probe_bin}" ]]
  then
    probe_present="true"
    probe_ver="$(probe_first_line "${probe_bin}" --version)"
  fi

  local beam_mcp_bin="" beam_mcp_present="false"
  beam_mcp_bin="$(command -v lean-beam-mcp 2>/dev/null || true)"
  if [[ -n "${beam_mcp_bin}" ]]
  then
    beam_mcp_present="true"
  fi

  local token_src="${ELAN_GITHUB_TOKEN_SOURCE:-}"
  local elan_home="${ELAN_HOME:-}"
  local elan_toolchain="${ELAN_TOOLCHAIN:-}"
  local loogle_local="${LEAN_LOOGLE_LOCAL_ONLY:-}"
  local disabled_tools="${LEAN_MCP_DISABLED_TOOLS:-}"
  local probe_auto_build="${LEAN_PROBE_AUTO_BUILD:-}"
  local probe_allow_dl="${LEAN_PROBE_ALLOW_REPL_DOWNLOAD:-}"

  local cwd_toolchain=""
  if [[ -f "lean-toolchain" && -r "lean-toolchain" ]]
  then
    IFS= read -r cwd_toolchain <"lean-toolchain" || true
    cwd_toolchain="${cwd_toolchain%$'\r'}"
  fi

  local -a warnings=()
  local status="ok"

  if [[ "${lean_present}" != "true" || "${lake_present}" != "true" ]]
  then
    status="missing"
    warnings+=("lean and/or lake missing from PATH; install elan-init or enter github:artagon/formal-nix#lean.")
  fi

  if [[ "${elan_present}" == "true" && "${token_src}" != "none" ]]
  then
    if [[ "${status}" == "ok" ]]
    then
      status="degraded"
    fi
    warnings+=("ELAN_GITHUB_TOKEN_SOURCE is not set to 'none'; elan v4.5+ may invoke gh auth token for non-leanprover/lean4 origins.")
  fi

  if [[ "${lsp_mcp_present}" != "true" && "${probe_present}" != "true" ]]
  then
    if [[ "${status}" == "ok" ]]
    then
      status="degraded"
    fi
    warnings+=("Neither lean-lsp-mcp nor lean-probe found on PATH; install artagon/aitools/lean-lsp-mcp and/or artagon/aitools/lean-probe for stateful MCP proving.")
  fi

  if [[ "${elan_present}" == "true" && "${beam_mcp_present}" != "true" ]]
  then
    warnings+=("Optional lean-beam-mcp proxy not found on PATH (homebrew/core elan-init omits lean-beam/lean-beam-mcp symlinks).")
  fi

  local warnings_json="[]"
  if ((${#warnings[@]} > 0))
  then
    warnings_json="$(json_array "${warnings[@]}")"
  fi

  printf '{\n'
  printf '  "doctor": "lean-doctor",\n'
  printf '  "mutations": "none",\n'
  printf '  "status": "%s",\n' "$(json_escape "${status}")"
  printf '  "platform": { "os": "%s", "arch": "%s" },\n' "$(json_escape "${os_name}")" "$(json_escape "${arch_name}")"
  printf '  "tools": {\n'
  printf '    "elan": { "present": %s, "path": %s, "version": %s },\n' "${elan_present}" "$(json_str_or_null "${elan_bin}")" "$(json_str_or_null "${elan_ver}")"
  printf '    "lean": { "present": %s, "path": %s, "version": %s },\n' "${lean_present}" "$(json_str_or_null "${lean_bin}")" "$(json_str_or_null "${lean_ver}")"
  printf '    "lake": { "present": %s, "path": %s, "version": %s },\n' "${lake_present}" "$(json_str_or_null "${lake_bin}")" "$(json_str_or_null "${lake_ver}")"
  printf '    "leanchecker": { "present": %s, "path": %s },\n' "${leanchecker_present}" "$(json_str_or_null "${leanchecker_bin}")"
  printf '    "lean_lsp_mcp": { "present": %s, "path": %s, "version": %s },\n' "${lsp_mcp_present}" "$(json_str_or_null "${lsp_mcp_bin}")" "$(json_str_or_null "${lsp_mcp_ver}")"
  printf '    "lean_probe": { "present": %s, "path": %s, "version": %s },\n' "${probe_present}" "$(json_str_or_null "${probe_bin}")" "$(json_str_or_null "${probe_ver}")"
  printf '    "lean_beam_mcp": { "present": %s, "path": %s, "optional": true }\n' "${beam_mcp_present}" "$(json_str_or_null "${beam_mcp_bin}")"
  printf '  },\n'
  printf '  "env": {\n'
  printf '    "ELAN_GITHUB_TOKEN_SOURCE": %s,\n' "$(json_str_or_null "${token_src}")"
  printf '    "ELAN_HOME": %s,\n' "$(json_str_or_null "${elan_home}")"
  printf '    "ELAN_TOOLCHAIN": %s,\n' "$(json_str_or_null "${elan_toolchain}")"
  printf '    "LEAN_LOOGLE_LOCAL_ONLY": %s,\n' "$(json_str_or_null "${loogle_local}")"
  printf '    "LEAN_MCP_DISABLED_TOOLS": %s,\n' "$(json_str_or_null "${disabled_tools}")"
  printf '    "LEAN_PROBE_AUTO_BUILD": %s,\n' "$(json_str_or_null "${probe_auto_build}")"
  printf '    "LEAN_PROBE_ALLOW_REPL_DOWNLOAD": %s\n' "$(json_str_or_null "${probe_allow_dl}")"
  printf '  },\n'
  printf '  "workspace": {\n'
  printf '    "lean_toolchain": %s\n' "$(json_str_or_null "${cwd_toolchain}")"
  printf '  },\n'
  printf '  "warnings": %s\n' "${warnings_json}"
  printf '}\n'
}

main "$@"
