#!/bin/bash
# dafny-doctor.sh [--json] [--help] — passive read-only diagnostic for Dafny.
#
# Checks:
#   1. dafny binary on PATH and reported version
#   2. dotnet runtime on PATH, DOTNET_ROOT, DOTNET_CLI_TELEMETRY_OPTOUT, DOTNET_NOLOGO
#   3. Bundled pinned Z3 binary next to dafny vs rolling z3 on PATH (flags Z3 5.x)
#   4. DAFNYLS_APP_DIR and Linux XDG_RUNTIME_DIR hardening state
#   5. Optional compilation backend runtimes (javac, node, go, python3, rustc)
#
# Strictly read-only: zero file writes, zero network calls, zero installs/builds.
# Exit codes: 0 diagnostic completed; 64 bad usage. Bash 3.2+ compatible.
# shellcheck disable=SC2311,SC2312
set -euo pipefail

readonly EX_USAGE=64

usage()
{
  cat <<'EOF'
Usage: dafny-doctor.sh [--json] [-h|--help]

Passive read-only environment audit for Dafny (.NET 10 + pinned Z3 4.16.0).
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
        printf 'dafny-doctor: parse_args failed: unknown argument "%s". Recovery: run dafny-doctor.sh --help.\n' "${arg}" >&2
        exit "${EX_USAGE}"
        ;;
    esac
  done

  local os_name="" arch_name=""
  os_name="$(uname -s 2>/dev/null || printf 'unknown')"
  arch_name="$(uname -m 2>/dev/null || printf 'unknown')"

  local dafny_bin="" dafny_ver="" dafny_present="false"
  local bundled_z3="" bundled_z3_found="false"
  dafny_bin="$(command -v dafny 2>/dev/null || true)"
  if [[ -n "${dafny_bin}" ]]
  then
    dafny_present="true"
    dafny_ver="$(probe_first_line "${dafny_bin}" --version)"
    local dafny_dir="" cand=""
    dafny_dir="$(dirname "${dafny_bin}")"
    for cand in \
      "${dafny_dir}/z3/bin/z3-4.16.0" \
      "${dafny_dir}/../libexec/z3/bin/z3-4.16.0" \
      "${dafny_dir}/z3/bin/z3-4.12.1" \
      "${dafny_dir}/../libexec/z3/bin/z3-4.12.1"
    do
      if [[ -x "${cand}" ]]
      then
        bundled_z3="${cand}"
        bundled_z3_found="true"
        break
      fi
    done
  fi

  local dotnet_bin="" dotnet_ver="" dotnet_present="false"
  dotnet_bin="$(command -v dotnet 2>/dev/null || true)"
  if [[ -n "${dotnet_bin}" ]]
  then
    dotnet_present="true"
    dotnet_ver="$(probe_first_line "${dotnet_bin}" --version)"
  fi

  local z3_bin="" z3_ver="" z3_present="false" z3_major_5_warning="false"
  z3_bin="$(command -v z3 2>/dev/null || true)"
  if [[ -n "${z3_bin}" ]]
  then
    z3_present="true"
    z3_ver="$(probe_first_line "${z3_bin}" --version)"
    case "${z3_ver}" in
      *"version 5."* | *" 5."*)
        z3_major_5_warning="true"
        ;;
      *)
        ;;
    esac
  fi

  local telemetry_optout="${DOTNET_CLI_TELEMETRY_OPTOUT:-}"
  local dotnet_nologo="${DOTNET_NOLOGO:-}"
  local dotnet_root="${DOTNET_ROOT:-}"
  local dafnyls_app_dir="${DAFNYLS_APP_DIR:-}"
  local xdg_runtime_dir="${XDG_RUNTIME_DIR:-}"

  local javac_present="false" node_present="false" go_present="false"
  local python3_present="false" rustc_present="false"
  if command -v javac >/dev/null 2>&1
  then
    javac_present="true"
  fi
  if command -v node >/dev/null 2>&1
  then
    node_present="true"
  fi
  if command -v go >/dev/null 2>&1
  then
    go_present="true"
  fi
  if command -v python3 >/dev/null 2>&1
  then
    python3_present="true"
  fi
  if command -v rustc >/dev/null 2>&1
  then
    rustc_present="true"
  fi

  local -a warnings=()
  local status="ok"

  if [[ "${dafny_present}" != "true" ]]
  then
    status="missing"
    warnings+=("dafny binary not found on PATH; install artagon/formal/dafny or enter github:artagon/formal-nix#dafny.")
  fi

  if [[ "${z3_major_5_warning}" == "true" && "${bundled_z3_found}" != "true" ]]
  then
    if [[ "${status}" == "ok" ]]
    then
      status="degraded"
    fi
    warnings+=("PATH z3 reports 5.x without a detected bundled pinned Z3 (4.16.0/4.12.1); pass --solver-path or install artagon/formal/z3@4.16.")
  fi

  if [[ "${telemetry_optout}" != "1" && "${telemetry_optout}" != "true" ]]
  then
    if [[ "${status}" == "ok" ]]
    then
      status="degraded"
    fi
    warnings+=("DOTNET_CLI_TELEMETRY_OPTOUT is not set to 1 in the ambient environment.")
  fi

  if [[ "${os_name}" == "Linux" && -z "${xdg_runtime_dir}" ]]
  then
    if [[ "${status}" == "ok" ]]
    then
      status="degraded"
    fi
    warnings+=("XDG_RUNTIME_DIR is unset on Linux; .NET named mutexes require an owned 0700 runtime directory.")
  fi

  local warnings_json="[]"
  if ((${#warnings[@]} > 0))
  then
    warnings_json="$(json_array "${warnings[@]}")"
  fi

  printf '{\n'
  printf '  "doctor": "dafny-doctor",\n'
  printf '  "mutations": "none",\n'
  printf '  "status": "%s",\n' "$(json_escape "${status}")"
  printf '  "platform": { "os": "%s", "arch": "%s" },\n' "$(json_escape "${os_name}")" "$(json_escape "${arch_name}")"
  printf '  "tools": {\n'
  printf '    "dafny": { "present": %s, "path": %s, "version": %s },\n' "${dafny_present}" "$(json_str_or_null "${dafny_bin}")" "$(json_str_or_null "${dafny_ver}")"
  printf '    "dotnet": { "present": %s, "path": %s, "version": %s },\n' "${dotnet_present}" "$(json_str_or_null "${dotnet_bin}")" "$(json_str_or_null "${dotnet_ver}")"
  printf '    "z3": { "present": %s, "path": %s, "version": %s, "bundled_pinned_found": %s, "bundled_pinned_path": %s, "rolling_5x_warning": %s }\n' \
    "${z3_present}" "$(json_str_or_null "${z3_bin}")" "$(json_str_or_null "${z3_ver}")" "${bundled_z3_found}" "$(json_str_or_null "${bundled_z3}")" "${z3_major_5_warning}"
  printf '  },\n'
  printf '  "env": {\n'
  printf '    "DOTNET_CLI_TELEMETRY_OPTOUT": %s,\n' "$(json_str_or_null "${telemetry_optout}")"
  printf '    "DOTNET_NOLOGO": %s,\n' "$(json_str_or_null "${dotnet_nologo}")"
  printf '    "DOTNET_ROOT": %s,\n' "$(json_str_or_null "${dotnet_root}")"
  printf '    "DAFNYLS_APP_DIR": %s,\n' "$(json_str_or_null "${dafnyls_app_dir}")"
  printf '    "XDG_RUNTIME_DIR": %s\n' "$(json_str_or_null "${xdg_runtime_dir}")"
  printf '  },\n'
  printf '  "backends": {\n'
  printf '    "java": %s,\n' "${javac_present}"
  printf '    "js_node": %s,\n' "${node_present}"
  printf '    "go": %s,\n' "${go_present}"
  printf '    "python": %s,\n' "${python3_present}"
  printf '    "rust": %s\n' "${rustc_present}"
  printf '  },\n'
  printf '  "warnings": %s\n' "${warnings_json}"
  printf '}\n'
}

main "$@"
