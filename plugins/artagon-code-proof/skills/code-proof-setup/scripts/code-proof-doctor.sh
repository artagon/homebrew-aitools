#!/bin/bash
# code-proof-doctor.sh [--json] [--checkout PATH] [--help]
# Clean-room MIT standalone passive read-only diagnostic for code-proof lanes.
#
# CRITICAL INVARIANT:
#   NEVER invokes upstream's mutating `preflight.sh`, NEVER runs `lake build`,
#   NEVER compiles `csyntax2sexp-rs`, NEVER writes files, and NEVER performs
#   network calls ("mutations": "none", "invoked_upstream_preflight": false).
#
# Exit codes: 0 diagnostic completed; 64 bad usage. Bash 3.2+ compatible.
# shellcheck disable=SC2311,SC2312
set -euo pipefail

readonly EX_USAGE=64

usage()
{
  cat <<'EOF'
Usage: code-proof-doctor.sh [--json] [--checkout PATH] [-h|--help]

Clean-room MIT passive read-only diagnostic for breeze, flight, and cert
verification lane prerequisites and optional user checkout metadata.
Writes zero files, makes zero network calls, and NEVER invokes upstream
mutating preflight.sh.

Options:
  --json             Emit machine-readable JSON (default)
  --checkout PATH    Read-only metadata inspection of an existing user checkout
  -h, --help         Show this help and exit 0

Exit codes:
  0   Diagnostic completed cleanly (inspect JSON fields for lane readiness)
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

probe_tool()
{
  command -v "${1}" 2>/dev/null || true
}

main()
{
  local checkout_dir=""

  while (($# > 0))
  do
    case "${1}" in
      --json)
        shift
        ;;
      --checkout)
        if (($# < 2))
        then
          printf 'code-proof-doctor: parse_args failed: --checkout requires a directory path.\n' >&2
          exit "${EX_USAGE}"
        fi
        checkout_dir="${2}"
        shift 2
        ;;
      -h | --help)
        usage
        exit 0
        ;;
      *)
        printf 'code-proof-doctor: parse_args failed: unknown argument "%s". Recovery: run code-proof-doctor.sh --help.\n' "${1}" >&2
        exit "${EX_USAGE}"
        ;;
    esac
  done

  if [[ -n "${checkout_dir}" && ! -d "${checkout_dir}" ]]
  then
    printf 'code-proof-doctor: validate_checkout failed: "%s" is not a directory.\n' "${checkout_dir}" >&2
    exit "${EX_USAGE}"
  fi

  local os_name="" arch_name=""
  os_name="$(uname -s 2>/dev/null || printf 'unknown')"
  arch_name="$(uname -m 2>/dev/null || printf 'unknown')"

  local cert_platform_supported="false"
  if [[ "${os_name}" == "Linux" && "${arch_name}" == "x86_64" ]]
  then
    cert_platform_supported="true"
  fi

  local bash_bin="" python3_bin="" git_bin="" jq_bin="" elan_bin="" lean_bin="" lake_bin=""
  local clang_bin="" go_bin="" gcc_bin="" rustc_bin="" nix_bin=""
  local bash_ok="false" python3_ok="false" python3_ge_311="false" git_ok="false" jq_ok="false"
  local elan_ok="false" lean_ok="false" lake_ok="false" clang_ok="false" go_ok="false"
  local gcc_ok="false" rustc_ok="false" nix_ok="false"
  local python3_ver=""

  bash_bin="$(probe_tool bash)"
  [[ -n "${bash_bin}" ]] && bash_ok="true"

  python3_bin="$(probe_tool python3)"
  if [[ -n "${python3_bin}" ]]
  then
    python3_ok="true"
    python3_ver="$("${python3_bin}" -c 'import sys; print(f"{sys.version_info[0]}.{sys.version_info[1]}")' 2>/dev/null || true)"
    if [[ "${python3_ver}" =~ ^([0-9]+)\.([0-9]+)$ ]]
    then
      local py_maj="${BASH_REMATCH[1]}"
      local py_min="${BASH_REMATCH[2]}"
      if ((10#${py_maj} > 3 || (10#${py_maj} == 3 && 10#${py_min} >= 11)))
      then
        python3_ge_311="true"
      fi
    fi
  fi

  git_bin="$(probe_tool git)"
  [[ -n "${git_bin}" ]] && git_ok="true"
  jq_bin="$(probe_tool jq)"
  [[ -n "${jq_bin}" ]] && jq_ok="true"
  elan_bin="$(probe_tool elan)"
  [[ -n "${elan_bin}" ]] && elan_ok="true"
  lean_bin="$(probe_tool lean)"
  [[ -n "${lean_bin}" ]] && lean_ok="true"
  lake_bin="$(probe_tool lake)"
  [[ -n "${lake_bin}" ]] && lake_ok="true"
  clang_bin="$(probe_tool clang)"
  [[ -n "${clang_bin}" ]] && clang_ok="true"
  go_bin="$(probe_tool go)"
  [[ -n "${go_bin}" ]] && go_ok="true"
  gcc_bin="$(probe_tool gcc)"
  [[ -n "${gcc_bin}" ]] && gcc_ok="true"
  rustc_bin="$(probe_tool rustc)"
  [[ -n "${rustc_bin}" ]] && rustc_ok="true"
  nix_bin="$(probe_tool nix)"
  [[ -n "${nix_bin}" ]] && nix_ok="true"

  local token_src="${ELAN_GITHUB_TOKEN_SOURCE:-}"

  # Optional strictly read-only checkout metadata probe (never executes scripts!).
  local co_provided="false" co_has_pins="false" co_has_license="false"
  local co_has_ledger="false" co_has_preflight="false"
  if [[ -n "${checkout_dir}" ]]
  then
    co_provided="true"
    [[ -f "${checkout_dir}/PINS.toml" ]] && co_has_pins="true"
    [[ -f "${checkout_dir}/LICENSE" ]] && co_has_license="true"
    [[ -f "${checkout_dir}/LEDGER.md" ]] && co_has_ledger="true"
    if [[ -e "${checkout_dir}/skills/code-proof/scripts/preflight.sh" || -e "${checkout_dir}/scripts/preflight.sh" ]]
    then
      co_has_preflight="true"
    fi
  fi

  local breeze_ready="false"
  if [[ "${bash_ok}" == "true" && "${python3_ge_311}" == "true" && "${git_ok}" == "true" && "${jq_ok}" == "true" && "${lean_ok}" == "true" && "${lake_ok}" == "true" ]]
  then
    breeze_ready="true"
  fi

  local cert_ready="false"
  if [[ "${breeze_ready}" == "true" && "${cert_platform_supported}" == "true" && "${gcc_ok}" == "true" && "${rustc_ok}" == "true" ]]
  then
    cert_ready="true"
  fi

  local -a warnings=()
  local status="ok"

  if [[ "${breeze_ready}" != "true" ]]
  then
    status="degraded"
    warnings+=("Missing one or more baseline prerequisites (bash, python3 >=3.11, git, jq, lean, lake).")
  fi

  if [[ "${cert_platform_supported}" != "true" ]]
  then
    warnings+=("Host ${os_name}/${arch_name} does not support the x86_64-linux cert lane (proofcert requires Linux x86_64).")
  fi

  if [[ "${elan_ok}" == "true" && "${token_src}" != "none" ]]
  then
    warnings+=("ELAN_GITHUB_TOKEN_SOURCE is not set to 'none'; set ELAN_GITHUB_TOKEN_SOURCE=none in isolated shells.")
  fi

  if [[ "${co_has_preflight}" == "true" ]]
  then
    warnings+=("Detected upstream preflight.sh in checkout; intentionally NOT executed because it mutates workspace/build state.")
  fi

  local warnings_json="[]"
  if ((${#warnings[@]} > 0))
  then
    warnings_json="$(json_array "${warnings[@]}")"
  fi

  printf '{\n'
  printf '  "doctor": "code-proof-doctor",\n'
  printf '  "license": "MIT",\n'
  printf '  "mutations": "none",\n'
  printf '  "invoked_upstream_preflight": false,\n'
  printf '  "status": "%s",\n' "$(json_escape "${status}")"
  printf '  "platform": { "os": "%s", "arch": "%s", "cert_lane_supported": %s },\n' \
    "$(json_escape "${os_name}")" "$(json_escape "${arch_name}")" "${cert_platform_supported}"
  printf '  "lanes": { "breeze_prereqs_ready": %s, "cert_prereqs_ready": %s },\n' \
    "${breeze_ready}" "${cert_ready}"
  printf '  "restricted_boundary": {\n'
  printf '    "plugin_clean_room_mit": true,\n'
  printf '    "upstream_nix_attr": "artagon/formal-nix#legacyPackages.<system>.restricted"\n'
  printf '  },\n'
  printf '  "tools": {\n'
  printf '    "bash": { "present": %s, "path": %s },\n' "${bash_ok}" "$(json_str_or_null "${bash_bin}")"
  printf '    "python3": { "present": %s, "path": %s, "version": %s, "ge_3_11": %s },\n' \
    "${python3_ok}" "$(json_str_or_null "${python3_bin}")" "$(json_str_or_null "${python3_ver}")" "${python3_ge_311}"
  printf '    "git": { "present": %s, "path": %s },\n' "${git_ok}" "$(json_str_or_null "${git_bin}")"
  printf '    "jq": { "present": %s, "path": %s },\n' "${jq_ok}" "$(json_str_or_null "${jq_bin}")"
  printf '    "elan": { "present": %s, "path": %s },\n' "${elan_ok}" "$(json_str_or_null "${elan_bin}")"
  printf '    "lean": { "present": %s, "path": %s },\n' "${lean_ok}" "$(json_str_or_null "${lean_bin}")"
  printf '    "lake": { "present": %s, "path": %s },\n' "${lake_ok}" "$(json_str_or_null "${lake_bin}")"
  printf '    "clang": { "present": %s, "path": %s },\n' "${clang_ok}" "$(json_str_or_null "${clang_bin}")"
  printf '    "go": { "present": %s, "path": %s },\n' "${go_ok}" "$(json_str_or_null "${go_bin}")"
  printf '    "gcc": { "present": %s, "path": %s },\n' "${gcc_ok}" "$(json_str_or_null "${gcc_bin}")"
  printf '    "rustc": { "present": %s, "path": %s },\n' "${rustc_ok}" "$(json_str_or_null "${rustc_bin}")"
  printf '    "nix": { "present": %s, "path": %s }\n' "${nix_ok}" "$(json_str_or_null "${nix_bin}")"
  printf '  },\n'
  printf '  "env": {\n'
  printf '    "ELAN_GITHUB_TOKEN_SOURCE": %s\n' "$(json_str_or_null "${token_src}")"
  printf '  },\n'
  printf '  "checkout": {\n'
  printf '    "provided": %s,\n' "${co_provided}"
  printf '    "path": %s,\n' "$(json_str_or_null "${checkout_dir}")"
  printf '    "has_pins_toml": %s,\n' "${co_has_pins}"
  printf '    "has_license": %s,\n' "${co_has_license}"
  printf '    "has_ledger_md": %s,\n' "${co_has_ledger}"
  printf '    "has_upstream_preflight_sh": %s\n' "${co_has_preflight}"
  printf '  },\n'
  printf '  "warnings": %s\n' "${warnings_json}"
  printf '}\n'
}

main "$@"
