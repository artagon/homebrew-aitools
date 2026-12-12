#!/bin/bash
# qmd-doctor.sh [--json] [--port PORT] [--help] — read-only health report for qmd.
#
# Checks:
#   1. qmd binary on PATH and version
#   2. Ambient CI and QMD_METAL_KEEP_RESIDENCY hazards
#   3. Host RAM and recommended QMD_EMBED_PARALLELISM tier (<24 -> 1, 24-48 -> 2, >48 -> 3)
#   4. index.yml macOS TCC path audit (~/Documents, ~/Desktop, ~/Downloads, ~/$HOME//)
#   5. env -u CI -u QMD_METAL_KEEP_RESIDENCY qmd status & qmd doctor
#   6. Local loopback http://127.0.0.1:${port}/health liveness check
#   7. macOS launchctl print for com.artagon.qmd-mcp & com.artagon.qmd-refresh (not_applicable on Linux)
#
# Read-only health check: writes no plugin files and makes zero network calls
# except http://127.0.0.1:${port}/health (note: `qmd status` and `qmd doctor`
# open QMD's local SQLite database). Exit codes: 0 qmd found; 69 qmd or jq
# (--json) unavailable; 64 bad usage. Bash 3.2+ compatible.
# shellcheck disable=SC2016,SC2310,SC2312
set -euo pipefail

readonly QMD_DOCTOR_EX_USAGE=64
readonly QMD_DOCTOR_EX_UNAVAILABLE=69
readonly QMD_DOCTOR_INSTALL='brew tap artagon/aitools && brew trust --formula artagon/aitools/qmd && HOMEBREW_VERIFY_ATTESTATIONS=1 brew install artagon/aitools/qmd'

QMD_OS=""
QMD_BIN=""
QMD_VERSION=""
QMD_CI_SET="false"
QMD_CI_HAZARD="false"
QMD_KEEP_RES_SET="false"
QMD_KEEP_RES_HAZARD="false"
QMD_EMBED_PAR_ENV=""
QMD_NO_RES_ENV=""
QMD_RAM_GIB=""
QMD_REC_PARALLELISM=""
QMD_RAM_TIER="unknown"

QMD_INDEX_PATH=""
QMD_INDEX_EXISTS="false"
QMD_INDEX_READABLE="false"
QMD_INDEX_TCC_APPLICABLE="false"
QMD_INDEX_TCC_STATUS="not_found"
QMD_INDEX_PATHS_CHECKED=0
QMD_TCC_RAW_PATHS=()
QMD_TCC_REASONS=()

QMD_STATUS_STATE="skipped"
QMD_STATUS_RC=""
QMD_STATUS_OUT=""
QMD_DOCTOR_STATE="skipped"
QMD_DOCTOR_RC=""
QMD_DOCTOR_OUT=""

QMD_HEALTH_URL=""
QMD_HEALTH_REACHABLE="false"
QMD_HEALTH_HTTP_STATUS=""
QMD_HEALTH_STATUS="down"
QMD_HEALTH_BODY=""

QMD_LAUNCHD_APPLICABLE="false"
QMD_MCP_SVC_STATUS="not_applicable"
QMD_MCP_SVC_TARGET=""
QMD_MCP_SVC_STATE=""
QMD_MCP_SVC_PID=""
QMD_MCP_SVC_LAST_EXIT=""
QMD_MCP_SVC_HAZARDS=()

QMD_REF_SVC_STATUS="not_applicable"
QMD_REF_SVC_TARGET=""
QMD_REF_SVC_STATE=""
QMD_REF_SVC_PID=""
QMD_REF_SVC_LAST_EXIT=""
QMD_REF_SVC_HAZARDS=()

QMD_WARNINGS=()
QMD_REMEDIATIONS=()
QMD_NORM_RESULT=""
QMD_CANON_RESULT=""

qmd_doctor::usage()
{
  cat <<'EOF'
Usage: qmd-doctor.sh [--json] [--port PORT] [-h|--help]

Read-only health and configuration audit for qmd v2.9.0+.
Writes zero files and contacts only http://127.0.0.1:<PORT>/health.

Options:
  --json         Emit a single JSON object (requires jq on PATH)
  --port PORT    Loopback daemon port to probe (default: 8181, range: 1-65535)
  -h, --help     Show this help and exit 0

Exit codes:
  0   qmd binary found on PATH and diagnostic report completed
  64  Usage error (unknown flag, invalid port, or unexpected argument)
  69  Required binary unavailable (qmd not on PATH, or jq missing with --json)
EOF
}

qmd_doctor::error()
{
  local op="${1}" cause="${2}" recovery="${3}"
  printf 'qmd-doctor: %s failed: %s. Recovery: %s\n' "${op}" "${cause}" "${recovery}" >&2
}

qmd_doctor::add_warning()
{
  local msg="${1}" rec="${2:-}"
  QMD_WARNINGS+=("${msg}")
  if [[ -n "${rec}" ]]
  then
    QMD_REMEDIATIONS+=("${rec}")
  fi
}

# Keep errexit in command substitutions on Bash 3.2. Callers pass a literal variable name.
qmd_doctor::capture()
{
  local destination="$1" captured=""
  shift
  captured="$(
    set -e
    "$@"
  )"
  printf -v "${destination}" '%s' "${captured}"
}

qmd_doctor::trim()
{
  local s="${1}"
  s="${s#"${s%%[![:space:]]*}"}"
  s="${s%"${s##*[![:space:]]}"}"
  printf '%s' "${s}"
}

qmd_doctor::normalize_path()
{
  local raw="${1}"
  local home_dir="${HOME:-}"
  local expanded="${raw}"
  if [[ -n "${home_dir}" ]]
  then
    # shellcheck disable=SC2016,SC2088 # Match literal YAML path prefixes (~, $HOME, ${HOME}).
    case "${expanded}" in
      '~')
        expanded="${home_dir}"
        ;;
      '~/'*)
        expanded="${home_dir}/${expanded#\~/}"
        ;;
      '$HOME')
        expanded="${home_dir}"
        ;;
      '$HOME/'*)
        expanded="${home_dir}/${expanded#\$HOME/}"
        ;;
      '${HOME}')
        expanded="${home_dir}"
        ;;
      '${HOME}/'*)
        expanded="${home_dir}/${expanded#\$\{HOME\}/}"
        ;;
      *)
        ;;
    esac
  fi

  local is_abs=0
  if [[ "${expanded}" == /* ]]
  then
    is_abs=1
  elif [[ -n "${PWD:-}" ]]
  then
    expanded="${PWD%/}/${expanded}"
    is_abs=1
  fi

  local parts=()
  IFS='/' read -r -a parts <<<"${expanded}"

  local stack=()
  local depth=0
  local part=""
  if ((${#parts[@]} > 0))
  then
    for part in "${parts[@]}"
    do
      if [[ -z "${part}" || "${part}" == "." ]]
      then
        continue
      elif [[ "${part}" == ".." ]]
      then
        if ((depth > 0))
        then
          depth=$((depth - 1))
          unset "stack[${depth}]"
        elif ((is_abs == 0))
        then
          stack[depth]=".."
          depth=$((depth + 1))
        fi
      else
        stack[depth]="${part}"
        depth=$((depth + 1))
      fi
    done
  fi

  local joined=""
  local idx=0
  while ((idx < depth))
  do
    if ((idx == 0))
    then
      joined="${stack[${idx}]}"
    else
      joined="${joined}/${stack[${idx}]}"
    fi
    idx=$((idx + 1))
  done

  if ((is_abs == 1))
  then
    QMD_NORM_RESULT="/${joined}"
  elif [[ -n "${joined}" ]]
  then
    QMD_NORM_RESULT="${joined}"
  else
    QMD_NORM_RESULT="."
  fi
}

qmd_doctor::canonicalize_path()
{
  local target="${1}"
  QMD_CANON_RESULT=""
  if [[ -z "${target}" || "${target}" != /* ]]
  then
    return 0
  fi

  if [[ -d "${target}" ]]
  then
    QMD_CANON_RESULT="$(cd -P -- "${target}" 2>/dev/null && pwd -P || :)"
    return 0
  fi

  if [[ -L "${target}" ]] && command -v readlink >/dev/null 2>&1
  then
    local link_dest=""
    link_dest="$(readlink "${target}" 2>/dev/null || :)"
    if [[ -n "${link_dest}" ]]
    then
      if [[ "${link_dest}" != /* ]]
      then
        local parent_dir="${target%/*}"
        if [[ -z "${parent_dir}" ]]
        then
          parent_dir="/"
        fi
        link_dest="${parent_dir%/}/${link_dest}"
      fi
      qmd_doctor::normalize_path "${link_dest}"
      target="${QMD_NORM_RESULT}"
      if [[ -d "${target}" ]]
      then
        QMD_CANON_RESULT="$(cd -P -- "${target}" 2>/dev/null && pwd -P || :)"
        return 0
      fi
    fi
  fi

  local cur="${target}" suffix="" base="" resolved_parent=""
  while [[ -n "${cur}" && "${cur}" != "/" ]]
  do
    if [[ -d "${cur}" ]]
    then
      resolved_parent="$(cd -P -- "${cur}" 2>/dev/null && pwd -P || :)"
      if [[ -n "${resolved_parent}" ]]
      then
        if [[ -n "${suffix}" ]]
        then
          QMD_CANON_RESULT="${resolved_parent%/}/${suffix}"
        else
          QMD_CANON_RESULT="${resolved_parent}"
        fi
      fi
      return 0
    fi
    base="${cur##*/}"
    if [[ -n "${suffix}" ]]
    then
      suffix="${base}/${suffix}"
    else
      suffix="${base}"
    fi
    cur="${cur%/*}"
    if [[ -z "${cur}" ]]
    then
      cur="/"
    fi
  done

  if [[ -n "${suffix}" ]]
  then
    QMD_CANON_RESULT="/${suffix}"
  else
    QMD_CANON_RESULT="/"
  fi
}

qmd_doctor::detect_env()
{
  if [[ -n "${CI:-}" ]]
  then
    QMD_CI_SET="true"
    QMD_CI_HAZARD="true"
    qmd_doctor::add_warning \
      "Ambient CI environment variable is set; qmd disables all local LLM operations when CI is truthy." \
      "Run qmd via 'env -u CI qmd ...' and keep CI unset in shell profiles and LaunchAgent plists."
  fi

  if [[ -n "${QMD_METAL_KEEP_RESIDENCY:-}" ]]
  then
    QMD_KEEP_RES_SET="true"
    case "${QMD_METAL_KEEP_RESIDENCY}" in
      0 | false | FALSE | no | NO)
        QMD_KEEP_RES_HAZARD="false"
        ;;
      *)
        QMD_KEEP_RES_HAZARD="true"
        qmd_doctor::add_warning \
          "Ambient QMD_METAL_KEEP_RESIDENCY is set; this fails qmd doctor and re-exposes libggml-metal exit SIGABRT 134." \
          "Unset QMD_METAL_KEEP_RESIDENCY and keep GGML_METAL_NO_RESIDENCY=1."
        ;;
    esac
  fi

  if [[ -n "${QMD_EMBED_PARALLELISM:-}" ]]
  then
    QMD_EMBED_PAR_ENV="${QMD_EMBED_PARALLELISM}"
  fi
  if [[ -n "${GGML_METAL_NO_RESIDENCY:-}" ]]
  then
    QMD_NO_RES_ENV="${GGML_METAL_NO_RESIDENCY}"
  fi
}

qmd_doctor::detect_ram()
{
  local bytes="" kb="" gib="" line="" val=""
  if [[ "${QMD_OS}" == "Darwin" ]]
  then
    if command -v sysctl >/dev/null 2>&1
    then
      bytes="$(sysctl -n hw.memsize 2>/dev/null || :)"
      if [[ "${bytes}" =~ ^[1-9][0-9]*$ ]] && ((${#bytes} <= 18))
      then
        gib=$(((10#${bytes} + 536870912) / 1073741824))
      fi
    fi
  elif [[ "${QMD_OS}" == "Linux" ]]
  then
    if [[ -r /proc/meminfo ]]
    then
      while IFS= read -r line || [[ -n "${line}" ]]
      do
        case "${line}" in
          MemTotal:*)
            read -r _ val _ <<<"${line}"
            if [[ "${val}" =~ ^[1-9][0-9]*$ ]] && ((${#val} <= 15))
            then
              kb="${val}"
              gib=$(((10#${kb} + 524288) / 1048576))
            fi
            break
            ;;
          *)
            ;;
        esac
      done </proc/meminfo
    fi
  fi

  if [[ -n "${gib}" ]]
  then
    QMD_RAM_GIB="${gib}"
    if ((gib < 24))
    then
      QMD_REC_PARALLELISM="1"
      QMD_RAM_TIER="<24 GiB"
    elif ((gib <= 48))
    then
      QMD_REC_PARALLELISM="2"
      QMD_RAM_TIER="24-48 GiB"
    else
      QMD_REC_PARALLELISM="3"
      QMD_RAM_TIER=">48 GiB"
    fi
  else
    QMD_RAM_GIB=""
    QMD_REC_PARALLELISM=""
    QMD_RAM_TIER="unknown"
  fi
}

qmd_doctor::extract_yaml_path_value()
{
  local raw="${1}"
  local val=""
  qmd_doctor::capture val qmd_doctor::trim "${raw}"
  if [[ -z "${val}" ]]
  then
    printf '%s' ""
    return 0
  fi
  case "${val}" in
    \"*)
      val="${val#\"}"
      val="${val%%\"*}"
      ;;
    \'*)
      val="${val#\'}"
      val="${val%%\'*}"
      ;;
    *)
      val="${val%% #*}"
      val="${val%%	#*}"
      qmd_doctor::capture val qmd_doctor::trim "${val}"
      ;;
  esac
  printf '%s' "${val}"
}

qmd_doctor::audit_index_yml()
{
  if [[ -n "${QMD_CONFIG_DIR:-}" ]]
  then
    QMD_INDEX_PATH="${QMD_CONFIG_DIR%/}/index.yml"
  elif [[ -n "${XDG_CONFIG_HOME:-}" ]]
  then
    QMD_INDEX_PATH="${XDG_CONFIG_HOME%/}/qmd/index.yml"
  else
    QMD_INDEX_PATH="${HOME:-}/.config/qmd/index.yml"
  fi

  if [[ "${QMD_OS}" == "Darwin" ]]
  then
    QMD_INDEX_TCC_APPLICABLE="true"
  else
    QMD_INDEX_TCC_APPLICABLE="false"
  fi

  if [[ ! -e "${QMD_INDEX_PATH}" ]]
  then
    QMD_INDEX_EXISTS="false"
    QMD_INDEX_READABLE="false"
    if [[ "${QMD_INDEX_TCC_APPLICABLE}" == "true" ]]
    then
      QMD_INDEX_TCC_STATUS="not_found"
    else
      QMD_INDEX_TCC_STATUS="not_applicable"
    fi
    return 0
  fi

  QMD_INDEX_EXISTS="true"
  if [[ ! -r "${QMD_INDEX_PATH}" ]]
  then
    QMD_INDEX_READABLE="false"
    QMD_INDEX_TCC_STATUS="unreadable"
    qmd_doctor::add_warning \
      "qmd index.yml exists at ${QMD_INDEX_PATH} but is not readable." \
      "Verify file permissions on ${QMD_INDEX_PATH} before running unattended refreshes."
    return 0
  fi
  QMD_INDEX_READABLE="true"

  local norm_home="" norm_home_lc="" canon_home="" canon_home_lc=""
  local home_roots_lc=()
  if [[ -n "${HOME:-}" ]]
  then
    qmd_doctor::normalize_path "${HOME}"
    norm_home="${QMD_NORM_RESULT}"
    norm_home_lc="$(printf '%s' "${norm_home}" | tr '[:upper:]' '[:lower:]')"
    home_roots_lc+=("${norm_home_lc}")
    qmd_doctor::canonicalize_path "${norm_home}"
    canon_home="${QMD_CANON_RESULT}"
    if [[ -n "${canon_home}" ]]
    then
      canon_home_lc="$(printf '%s' "${canon_home}" | tr '[:upper:]' '[:lower:]')"
      if [[ "${canon_home_lc}" != "${norm_home_lc}" ]]
      then
        home_roots_lc+=("${canon_home_lc}")
      fi
    fi
  fi

  local in_collections=0
  local line="" trimmed="" raw_val="" norm_path="" norm_path_lc="" canon_path="" canon_path_lc="" reason=""
  local tcc_dir="" h_lc="" cand_lc="" prot=""
  local cand_paths_lc=()
  while IFS= read -r line || [[ -n "${line}" ]]
  do
    case "${line}" in
      [A-Za-z0-9_-]*:*)
        case "${line}" in
          collections:*)
            in_collections=1
            ;;
          *)
            in_collections=0
            ;;
        esac
        continue
        ;;
      *)
        ;;
    esac

    if ((in_collections == 0))
    then
      continue
    fi

    qmd_doctor::capture trimmed qmd_doctor::trim "${line}"
    if [[ -z "${trimmed}" || "${trimmed}" == \#* ]]
    then
      continue
    fi
    case "${trimmed}" in
      -\ path:* | -\ path\ *)
        trimmed="${trimmed#-\ }"
        ;;
      *)
        ;;
    esac
    case "${trimmed}" in
      path:*)
        qmd_doctor::capture raw_val qmd_doctor::extract_yaml_path_value "${trimmed#path:}"
        if [[ -z "${raw_val}" ]]
        then
          continue
        fi
        QMD_INDEX_PATHS_CHECKED=$((QMD_INDEX_PATHS_CHECKED + 1))
        if [[ "${QMD_INDEX_TCC_APPLICABLE}" != "true" ]]
        then
          continue
        fi
        qmd_doctor::normalize_path "${raw_val}"
        norm_path="${QMD_NORM_RESULT}"
        norm_path_lc="$(printf '%s' "${norm_path}" | tr '[:upper:]' '[:lower:]')"
        cand_paths_lc=("${norm_path_lc}")
        qmd_doctor::canonicalize_path "${norm_path}"
        canon_path="${QMD_CANON_RESULT}"
        if [[ -n "${canon_path}" ]]
        then
          canon_path_lc="$(printf '%s' "${canon_path}" | tr '[:upper:]' '[:lower:]')"
          if [[ "${canon_path_lc}" != "${norm_path_lc}" ]]
          then
            cand_paths_lc+=("${canon_path_lc}")
          fi
        fi

        reason=""
        if ((${#cand_paths_lc[@]} > 0))
        then
          for cand_lc in "${cand_paths_lc[@]}"
          do
            if [[ "${cand_lc}" == "/" ]]
            then
              reason="ancestor_of_home"
              break
            fi
            if ((${#home_roots_lc[@]} > 0))
            then
              for h_lc in "${home_roots_lc[@]}"
              do
                if [[ "${h_lc}" == "${cand_lc}" || "${h_lc}" == "${cand_lc}/"* ]]
                then
                  reason="ancestor_of_home"
                  break
                fi
                for tcc_dir in documents desktop downloads
                do
                  prot="${h_lc%/}/${tcc_dir}"
                  if [[ "${cand_lc}" == "${prot}" || "${cand_lc}" == "${prot}/"* ]]
                  then
                    reason="tcc_protected_dir"
                    break
                  fi
                done
                if [[ -n "${reason}" ]]
                then
                  break
                fi
              done
            fi
            if [[ -n "${reason}" ]]
            then
              break
            fi
          done
        fi
        if [[ -n "${reason}" ]]
        then
          QMD_TCC_RAW_PATHS+=("${raw_val}")
          QMD_TCC_REASONS+=("${reason}")
        fi
        ;;
      *)
        ;;
    esac
  done <"${QMD_INDEX_PATH}"

  if [[ "${QMD_INDEX_TCC_APPLICABLE}" != "true" ]]
  then
    QMD_INDEX_TCC_STATUS="not_applicable"
  elif ((${#QMD_TCC_RAW_PATHS[@]} > 0))
  then
    QMD_INDEX_TCC_STATUS="warn"
    qmd_doctor::add_warning \
      "index.yml contains ${#QMD_TCC_RAW_PATHS[@]} macOS TCC-sensitive collection path(s); unattended launchd refreshes scan all collections unconditionally and will hang." \
      "Remove ~/Documents, ~/Desktop, ~/Downloads, and ancestor ~/\$HOME// paths from ${QMD_INDEX_PATH} (or disable com.artagon.qmd-refresh and run qmd update interactively)."
  else
    QMD_INDEX_TCC_STATUS="ok"
  fi
}

qmd_doctor::probe_qmd_commands()
{
  if [[ -z "${QMD_BIN}" ]]
  then
    QMD_STATUS_STATE="skipped"
    QMD_DOCTOR_STATE="skipped"
    return 0
  fi

  local out="" rc=0
  if out="$(env -u CI -u QMD_METAL_KEEP_RESIDENCY "${QMD_BIN}" status 2>&1)"
  then
    rc=0
  else
    rc=$?
  fi
  QMD_STATUS_RC="${rc}"
  QMD_STATUS_OUT="${out:0:1024}"
  if ((rc == 0))
  then
    QMD_STATUS_STATE="ok"
  else
    QMD_STATUS_STATE="error"
    qmd_doctor::add_warning \
      "qmd status exited with code ${rc}." \
      "Inspect 'env -u CI -u QMD_METAL_KEEP_RESIDENCY qmd status' and verify index.yml and SQLite index health."
  fi

  out=""
  rc=0
  if out="$(env -u CI -u QMD_METAL_KEEP_RESIDENCY "${QMD_BIN}" doctor 2>&1)"
  then
    rc=0
  else
    rc=$?
  fi
  QMD_DOCTOR_RC="${rc}"
  QMD_DOCTOR_OUT="${out:0:1024}"
  if ((rc == 0))
  then
    QMD_DOCTOR_STATE="ok"
  else
    QMD_DOCTOR_STATE="error"
    qmd_doctor::add_warning \
      "qmd doctor exited with code ${rc}." \
      "Run 'env -u CI -u QMD_METAL_KEEP_RESIDENCY qmd doctor' and remediate any reported Metal, GGUF, or vec0 errors."
  fi
}

qmd_doctor::probe_health()
{
  local port="${1}"
  QMD_HEALTH_URL="http://127.0.0.1:${port}/health"
  if ! command -v curl >/dev/null 2>&1
  then
    QMD_HEALTH_REACHABLE="false"
    QMD_HEALTH_HTTP_STATUS=""
    QMD_HEALTH_STATUS="unavailable"
    QMD_HEALTH_BODY="curl not found on PATH"
    qmd_doctor::add_warning \
      "curl is not on PATH; could not probe ${QMD_HEALTH_URL}." \
      "Install curl or verify the loopback daemon manually on ${QMD_HEALTH_URL}."
    return 0
  fi

  local raw="" curl_rc=0 code="" body=""
  if raw="$(curl -q -sS --noproxy '*' --connect-timeout 2 --max-time 3 -w $'\n%{http_code}' "${QMD_HEALTH_URL}" 2>/dev/null)"
  then
    curl_rc=0
  else
    curl_rc=$?
  fi

  if ((curl_rc == 0)) && [[ -n "${raw}" ]]
  then
    code="${raw##*$'\n'}"
    if [[ "${raw}" == *$'\n'* ]]
    then
      body="${raw%$'\n'*}"
    else
      body=""
    fi
  fi

  if ((curl_rc != 0)) || ! [[ "${code}" =~ ^[1-5][0-9][0-9]$ ]]
  then
    QMD_HEALTH_REACHABLE="false"
    QMD_HEALTH_HTTP_STATUS=""
    QMD_HEALTH_STATUS="down"
    QMD_HEALTH_BODY=""
    qmd_doctor::add_warning \
      "Loopback qmd HTTP daemon is not reachable at ${QMD_HEALTH_URL}." \
      "Start com.artagon.qmd-mcp or run 'env -u CI -u QMD_METAL_KEEP_RESIDENCY qmd mcp --http --host 127.0.0.1 --port ${port}' (or use local qmd CLI fallback)."
  elif [[ "${code}" == "200" ]]
  then
    QMD_HEALTH_REACHABLE="true"
    QMD_HEALTH_HTTP_STATUS="${code}"
    QMD_HEALTH_STATUS="ok"
    QMD_HEALTH_BODY="${body:0:512}"
  else
    QMD_HEALTH_REACHABLE="true"
    QMD_HEALTH_HTTP_STATUS="${code}"
    QMD_HEALTH_STATUS="error"
    QMD_HEALTH_BODY="${body:0:512}"
    qmd_doctor::add_warning \
      "Loopback health endpoint ${QMD_HEALTH_URL} returned HTTP ${code}." \
      "Inspect ~/.local/state/qmd/mcp.err.log and confirm the process listening on 127.0.0.1:${port} is qmd."
  fi
}

qmd_doctor::probe_one_launchd_service()
{
  local label="${1}" uid="${2}"
  local target="gui/${uid}/${label}"
  local out="" rc=0
  local svc_status="not_loaded" svc_state="" svc_pid="" svc_last_exit=""
  local hazards=()

  if out="$(launchctl print "${target}" 2>&1)"
  then
    rc=0
  else
    rc=$?
  fi

  if ((rc == 0))
  then
    svc_status="loaded"
    local line="" trimmed="" depth=0 in_env=0 env_depth=0 val=""
    while IFS= read -r line || [[ -n "${line}" ]]
    do
      qmd_doctor::capture trimmed qmd_doctor::trim "${line}"
      if [[ -z "${trimmed}" ]]
      then
        continue
      fi
      # Ignore balanced single-line empty blocks such as `environment = {}`.
      if [[ "${trimmed}" == *"{"*"}"* ]]
      then
        continue
      fi
      if [[ "${trimmed}" == *"{" ]]
      then
        if ((depth == 1)) && [[ "${trimmed}" == "environment = {" ]]
        then
          in_env=1
          env_depth=2
        fi
        depth=$((depth + 1))
        continue
      fi
      if [[ "${trimmed}" == "}"* ]]
      then
        if ((in_env == 1 && depth == env_depth))
        then
          in_env=0
        fi
        if ((depth > 0))
        then
          depth=$((depth - 1))
        fi
        continue
      fi

      if ((in_env == 1 && depth == env_depth))
      then
        case "${trimmed}" in
          CI\ =\>*)
            qmd_doctor::capture val qmd_doctor::trim "${trimmed#CI =>}"
            if [[ -n "${val}" ]]
            then
              hazards+=("CI")
            fi
            ;;
          QMD_METAL_KEEP_RESIDENCY\ =\>*)
            qmd_doctor::capture val qmd_doctor::trim "${trimmed#QMD_METAL_KEEP_RESIDENCY =>}"
            case "${val}" in
              "" | 0 | false | FALSE | no | NO)
                ;;
              *)
                hazards+=("QMD_METAL_KEEP_RESIDENCY")
                ;;
            esac
            ;;
          *)
            ;;
        esac
        continue
      fi

      if ((depth == 1))
      then
        case "${trimmed}" in
          state\ =\ *)
            qmd_doctor::capture svc_state qmd_doctor::trim "${trimmed#state =}"
            if [[ "${svc_state}" == "running" ]]
            then
              svc_status="running"
            fi
            ;;
          pid\ =\ *)
            qmd_doctor::capture val qmd_doctor::trim "${trimmed#pid =}"
            if [[ "${val}" =~ ^[1-9][0-9]*$ ]]
            then
              svc_pid="${val}"
            fi
            ;;
          last\ exit\ code\ =\ *)
            qmd_doctor::capture svc_last_exit qmd_doctor::trim "${trimmed#last exit code =}"
            ;;
          *)
            ;;
        esac
      fi
    done <<<"${out}"

    if ((${#hazards[@]} > 0))
    then
      qmd_doctor::add_warning \
        "LaunchAgent ${label} environment contains hazardous variable(s): ${hazards[*]}." \
        "Remove CI and QMD_METAL_KEEP_RESIDENCY from ~/Library/LaunchAgents/${label}.plist and reload the LaunchAgent."
    fi
  fi

  case "${label}" in
    com.artagon.qmd-mcp)
      QMD_MCP_SVC_STATUS="${svc_status}"
      QMD_MCP_SVC_TARGET="${target}"
      QMD_MCP_SVC_STATE="${svc_state}"
      QMD_MCP_SVC_PID="${svc_pid}"
      QMD_MCP_SVC_LAST_EXIT="${svc_last_exit}"
      if ((${#hazards[@]} > 0))
      then
        QMD_MCP_SVC_HAZARDS=("${hazards[@]}")
      else
        QMD_MCP_SVC_HAZARDS=()
      fi
      ;;
    com.artagon.qmd-refresh)
      QMD_REF_SVC_STATUS="${svc_status}"
      QMD_REF_SVC_TARGET="${target}"
      QMD_REF_SVC_STATE="${svc_state}"
      QMD_REF_SVC_PID="${svc_pid}"
      QMD_REF_SVC_LAST_EXIT="${svc_last_exit}"
      if ((${#hazards[@]} > 0))
      then
        QMD_REF_SVC_HAZARDS=("${hazards[@]}")
      else
        QMD_REF_SVC_HAZARDS=()
      fi
      ;;
    *)
      ;;
  esac
}

qmd_doctor::probe_launchd()
{
  if [[ "${QMD_OS}" != "Darwin" ]]
  then
    QMD_LAUNCHD_APPLICABLE="false"
    QMD_MCP_SVC_STATUS="not_applicable"
    QMD_REF_SVC_STATUS="not_applicable"
    return 0
  fi

  QMD_LAUNCHD_APPLICABLE="true"
  if ! command -v launchctl >/dev/null 2>&1
  then
    QMD_MCP_SVC_STATUS="unavailable"
    QMD_REF_SVC_STATUS="unavailable"
    qmd_doctor::add_warning \
      "launchctl is not on PATH on macOS; could not inspect LaunchAgents." \
      "Ensure /bin is on PATH and re-run qmd-doctor.sh."
    return 0
  fi

  local uid=""
  uid="$(id -u)"
  qmd_doctor::probe_one_launchd_service "com.artagon.qmd-mcp" "${uid}"
  qmd_doctor::probe_one_launchd_service "com.artagon.qmd-refresh" "${uid}"
}

qmd_doctor::json_string_array()
{
  if (($# == 0))
  then
    printf '[]'
    return 0
  fi
  jq -nc '$ARGS.positional' --args -- "$@"
}

qmd_doctor::json_nullable_int()
{
  local val="${1:-}"
  if [[ "${val}" =~ ^(0|-?[1-9][0-9]*)$ ]]
  then
    printf '%s' "${val}"
  else
    printf 'null'
  fi
}

qmd_doctor::json_nullable_str()
{
  local val="${1:-}"
  if [[ -n "${val}" ]]
  then
    jq -nc --arg v "${val}" '$v'
  else
    printf 'null'
  fi
}

qmd_doctor::emit_json()
{
  local port="${1}" overall="${2}"
  local qmd_found="false" qmd_fix_json="null"
  if [[ -n "${QMD_BIN}" ]]
  then
    qmd_found="true"
  else
    qmd_fix_json="$(jq -nc --arg v "${QMD_DOCTOR_INSTALL}" '$v')"
  fi

  local tcc_json='[]'
  local idx=0
  while ((idx < ${#QMD_TCC_RAW_PATHS[@]}))
  do
    tcc_json="$(jq -nc \
      --argjson arr "${tcc_json}" \
      --arg raw "${QMD_TCC_RAW_PATHS[${idx}]}" \
      --arg reason "${QMD_TCC_REASONS[${idx}]}" \
      '$arr + [{raw_path: $raw, reason: $reason}]')"
    idx=$((idx + 1))
  done

  local warnings_json='[]' remediations_json='[]'
  if ((${#QMD_WARNINGS[@]} > 0))
  then
    qmd_doctor::capture warnings_json qmd_doctor::json_string_array "${QMD_WARNINGS[@]}"
  fi
  if ((${#QMD_REMEDIATIONS[@]} > 0))
  then
    qmd_doctor::capture remediations_json qmd_doctor::json_string_array "${QMD_REMEDIATIONS[@]}"
  fi

  local mcp_hazards_json='[]' ref_hazards_json='[]'
  if ((${#QMD_MCP_SVC_HAZARDS[@]} > 0))
  then
    qmd_doctor::capture mcp_hazards_json qmd_doctor::json_string_array "${QMD_MCP_SVC_HAZARDS[@]}"
  fi
  if ((${#QMD_REF_SVC_HAZARDS[@]} > 0))
  then
    qmd_doctor::capture ref_hazards_json qmd_doctor::json_string_array "${QMD_REF_SVC_HAZARDS[@]}"
  fi

  local qmd_path_json qmd_ver_json embed_env_json no_res_env_json
  qmd_doctor::capture qmd_path_json qmd_doctor::json_nullable_str "${QMD_BIN}"
  qmd_doctor::capture qmd_ver_json qmd_doctor::json_nullable_str "${QMD_VERSION}"
  qmd_doctor::capture embed_env_json qmd_doctor::json_nullable_str "${QMD_EMBED_PAR_ENV}"
  qmd_doctor::capture no_res_env_json qmd_doctor::json_nullable_str "${QMD_NO_RES_ENV}"

  local ram_json rec_par_json status_rc_json status_out_json doctor_rc_json doctor_out_json
  qmd_doctor::capture ram_json qmd_doctor::json_nullable_int "${QMD_RAM_GIB}"
  qmd_doctor::capture rec_par_json qmd_doctor::json_nullable_int "${QMD_REC_PARALLELISM}"
  qmd_doctor::capture status_rc_json qmd_doctor::json_nullable_int "${QMD_STATUS_RC}"
  qmd_doctor::capture status_out_json qmd_doctor::json_nullable_str "${QMD_STATUS_OUT}"
  qmd_doctor::capture doctor_rc_json qmd_doctor::json_nullable_int "${QMD_DOCTOR_RC}"
  qmd_doctor::capture doctor_out_json qmd_doctor::json_nullable_str "${QMD_DOCTOR_OUT}"

  local health_http_json health_body_json
  qmd_doctor::capture health_http_json qmd_doctor::json_nullable_int "${QMD_HEALTH_HTTP_STATUS}"
  qmd_doctor::capture health_body_json qmd_doctor::json_nullable_str "${QMD_HEALTH_BODY}"

  local mcp_target_json mcp_state_json mcp_pid_json mcp_exit_json
  qmd_doctor::capture mcp_target_json qmd_doctor::json_nullable_str "${QMD_MCP_SVC_TARGET}"
  qmd_doctor::capture mcp_state_json qmd_doctor::json_nullable_str "${QMD_MCP_SVC_STATE}"
  qmd_doctor::capture mcp_pid_json qmd_doctor::json_nullable_int "${QMD_MCP_SVC_PID}"
  qmd_doctor::capture mcp_exit_json qmd_doctor::json_nullable_str "${QMD_MCP_SVC_LAST_EXIT}"

  local ref_target_json ref_state_json ref_pid_json ref_exit_json
  qmd_doctor::capture ref_target_json qmd_doctor::json_nullable_str "${QMD_REF_SVC_TARGET}"
  qmd_doctor::capture ref_state_json qmd_doctor::json_nullable_str "${QMD_REF_SVC_STATE}"
  qmd_doctor::capture ref_pid_json qmd_doctor::json_nullable_int "${QMD_REF_SVC_PID}"
  qmd_doctor::capture ref_exit_json qmd_doctor::json_nullable_str "${QMD_REF_SVC_LAST_EXIT}"

  jq -nc \
    --arg overall "${overall}" \
    --arg os "${QMD_OS}" \
    --argjson qmd_found "${qmd_found}" \
    --argjson qmd_path "${qmd_path_json}" \
    --argjson qmd_version "${qmd_ver_json}" \
    --argjson qmd_fix "${qmd_fix_json}" \
    --argjson ci_set "${QMD_CI_SET}" \
    --argjson ci_hazard "${QMD_CI_HAZARD}" \
    --argjson keep_res_set "${QMD_KEEP_RES_SET}" \
    --argjson keep_res_hazard "${QMD_KEEP_RES_HAZARD}" \
    --argjson embed_env "${embed_env_json}" \
    --argjson no_res_env "${no_res_env_json}" \
    --argjson ram_gib "${ram_json}" \
    --argjson rec_par "${rec_par_json}" \
    --arg ram_tier "${QMD_RAM_TIER}" \
    --arg idx_path "${QMD_INDEX_PATH}" \
    --argjson idx_exists "${QMD_INDEX_EXISTS}" \
    --argjson idx_readable "${QMD_INDEX_READABLE}" \
    --argjson idx_tcc_app "${QMD_INDEX_TCC_APPLICABLE}" \
    --arg idx_tcc_status "${QMD_INDEX_TCC_STATUS}" \
    --argjson idx_checked "${QMD_INDEX_PATHS_CHECKED}" \
    --argjson tcc_findings "${tcc_json}" \
    --arg st_state "${QMD_STATUS_STATE}" \
    --argjson st_rc "${status_rc_json}" \
    --argjson st_out "${status_out_json}" \
    --arg dr_state "${QMD_DOCTOR_STATE}" \
    --argjson dr_rc "${doctor_rc_json}" \
    --argjson dr_out "${doctor_out_json}" \
    --arg health_url "${QMD_HEALTH_URL}" \
    --argjson port "${port}" \
    --argjson health_reach "${QMD_HEALTH_REACHABLE}" \
    --argjson health_http "${health_http_json}" \
    --arg health_status "${QMD_HEALTH_STATUS}" \
    --argjson health_body "${health_body_json}" \
    --argjson launchd_app "${QMD_LAUNCHD_APPLICABLE}" \
    --arg mcp_status "${QMD_MCP_SVC_STATUS}" \
    --argjson mcp_target "${mcp_target_json}" \
    --argjson mcp_state "${mcp_state_json}" \
    --argjson mcp_pid "${mcp_pid_json}" \
    --argjson mcp_exit "${mcp_exit_json}" \
    --argjson mcp_hazards "${mcp_hazards_json}" \
    --arg ref_status "${QMD_REF_SVC_STATUS}" \
    --argjson ref_target "${ref_target_json}" \
    --argjson ref_state "${ref_state_json}" \
    --argjson ref_pid "${ref_pid_json}" \
    --argjson ref_exit "${ref_exit_json}" \
    --argjson ref_hazards "${ref_hazards_json}" \
    --argjson warnings "${warnings_json}" \
    --argjson remediations "${remediations_json}" \
    '{
      overall: $overall,
      os: $os,
      qmd: {found: $qmd_found, path: $qmd_path, version: $qmd_version, fix: $qmd_fix},
      environment: {
        ci_set: $ci_set,
        ci_hazard: $ci_hazard,
        metal_keep_residency_set: $keep_res_set,
        metal_keep_residency_hazard: $keep_res_hazard,
        embed_parallelism: $embed_env,
        metal_no_residency: $no_res_env
      },
      host: {
        ram_gib: $ram_gib,
        recommended_embed_parallelism: $rec_par,
        tier: $ram_tier
      },
      index_config: {
        path: $idx_path,
        exists: $idx_exists,
        readable: $idx_readable,
        tcc_applicable: $idx_tcc_app,
        tcc_status: $idx_tcc_status,
        collection_paths_checked: $idx_checked,
        tcc_findings: $tcc_findings
      },
      qmd_status: {status: $st_state, exit_code: $st_rc, output: $st_out},
      qmd_doctor: {status: $dr_state, exit_code: $dr_rc, output: $dr_out},
      health: {
        url: $health_url,
        port: $port,
        reachable: $health_reach,
        http_status: $health_http,
        status: $health_status,
        body: $health_body
      },
      launchd: {
        applicable: $launchd_app,
        services: {
          "com.artagon.qmd-mcp": {
            status: $mcp_status,
            target: $mcp_target,
            state: $mcp_state,
            pid: $mcp_pid,
            last_exit_code: $mcp_exit,
            env_hazards: $mcp_hazards
          },
          "com.artagon.qmd-refresh": {
            status: $ref_status,
            target: $ref_target,
            state: $ref_state,
            pid: $ref_pid,
            last_exit_code: $ref_exit,
            env_hazards: $ref_hazards
          }
        }
      },
      warnings: $warnings,
      remediations: $remediations,
      mutations: "none"
    }'
}

qmd_doctor::emit_text()
{
  local overall="${1}"
  printf 'qmd-doctor summary: overall=%s os=%s mutations=none\n' "${overall}" "${QMD_OS}"
  if [[ -n "${QMD_BIN}" ]]
  then
    printf '  qmd: path=%s version=%s\n' "${QMD_BIN}" "${QMD_VERSION:-unknown}"
  else
    printf '  qmd: missing (install: %s)\n' "${QMD_DOCTOR_INSTALL}"
  fi
  printf '  env: ci_hazard=%s metal_keep_residency_hazard=%s embed_parallelism=%s\n' \
    "${QMD_CI_HAZARD}" "${QMD_KEEP_RES_HAZARD}" "${QMD_EMBED_PAR_ENV:-unset}"
  printf '  host: ram_gib=%s tier=%s recommended_QMD_EMBED_PARALLELISM=%s\n' \
    "${QMD_RAM_GIB:-unknown}" "${QMD_RAM_TIER}" "${QMD_REC_PARALLELISM:-unknown}"
  printf '  index.yml: path=%s exists=%s tcc_status=%s checked=%s findings=%s\n' \
    "${QMD_INDEX_PATH}" "${QMD_INDEX_EXISTS}" "${QMD_INDEX_TCC_STATUS}" "${QMD_INDEX_PATHS_CHECKED}" "${#QMD_TCC_RAW_PATHS[@]}"
  printf '  qmd status: %s (exit=%s)\n' "${QMD_STATUS_STATE}" "${QMD_STATUS_RC:-skipped}"
  printf '  qmd doctor: %s (exit=%s)\n' "${QMD_DOCTOR_STATE}" "${QMD_DOCTOR_RC:-skipped}"
  printf '  health: url=%s status=%s http=%s\n' \
    "${QMD_HEALTH_URL}" "${QMD_HEALTH_STATUS}" "${QMD_HEALTH_HTTP_STATUS:-none}"
  printf '  launchd: applicable=%s mcp=%s refresh=%s\n' \
    "${QMD_LAUNCHD_APPLICABLE}" "${QMD_MCP_SVC_STATUS}" "${QMD_REF_SVC_STATUS}"
  if ((${#QMD_WARNINGS[@]} > 0))
  then
    local w=""
    printf 'Warnings:\n'
    for w in "${QMD_WARNINGS[@]}"
    do
      printf '  - %s\n' "${w}"
    done
  fi
  if ((${#QMD_REMEDIATIONS[@]} > 0))
  then
    local r=""
    printf 'Remediations:\n'
    for r in "${QMD_REMEDIATIONS[@]}"
    do
      printf '  - %s\n' "${r}"
    done
  fi
}

qmd_doctor::main()
{
  local json_mode=0
  local port="8181"
  local arg=""
  while (($# > 0))
  do
    arg="${1}"
    case "${arg}" in
      -h | --help)
        qmd_doctor::usage
        return 0
        ;;
      --json)
        json_mode=1
        shift
        ;;
      --port)
        if (($# < 2))
        then
          qmd_doctor::error "argument parsing" "--port requires a numeric port value" "pass --port 8181 (range 1-65535) or run with --help"
          return "${QMD_DOCTOR_EX_USAGE}"
        fi
        port="${2}"
        shift 2
        ;;
      --port=*)
        port="${arg#--port=}"
        shift
        ;;
      --)
        shift
        if (($# > 0))
        then
          qmd_doctor::error "argument parsing" "unexpected positional argument: ${1}" "run qmd-doctor.sh --help for supported options"
          return "${QMD_DOCTOR_EX_USAGE}"
        fi
        break
        ;;
      -*)
        qmd_doctor::error "argument parsing" "unknown option: ${arg}" "run qmd-doctor.sh --help for supported options"
        return "${QMD_DOCTOR_EX_USAGE}"
        ;;
      *)
        qmd_doctor::error "argument parsing" "unexpected positional argument: ${arg}" "run qmd-doctor.sh --help for supported options"
        return "${QMD_DOCTOR_EX_USAGE}"
        ;;
    esac
  done

  if ! [[ "${port}" =~ ^[1-9][0-9]*$ ]] || ((${#port} > 5)) || ((10#${port} < 1 || 10#${port} > 65535))
  then
    qmd_doctor::error "port validation" "invalid port '${port}'" "pass a decimal integer port between 1 and 65535 without leading zeros (default: 8181)"
    return "${QMD_DOCTOR_EX_USAGE}"
  fi

  if ((json_mode == 1)) && ! command -v jq >/dev/null 2>&1
  then
    qmd_doctor::error "JSON formatting" "jq is not installed on PATH" "install jq (brew install jq) or re-run without --json"
    return "${QMD_DOCTOR_EX_UNAVAILABLE}"
  fi

  QMD_OS="$(uname -s 2>/dev/null || printf 'unknown')"
  QMD_BIN="$(command -v qmd 2>/dev/null || :)"
  if [[ -n "${QMD_BIN}" ]]
  then
    local raw_ver=""
    raw_ver="$(env -u CI -u QMD_METAL_KEEP_RESIDENCY "${QMD_BIN}" --version 2>/dev/null || :)"
    raw_ver="${raw_ver%%$'\n'*}"
    qmd_doctor::capture QMD_VERSION qmd_doctor::trim "${raw_ver}"
  fi

  qmd_doctor::detect_env
  qmd_doctor::detect_ram
  qmd_doctor::audit_index_yml
  qmd_doctor::probe_qmd_commands
  qmd_doctor::probe_health "${port}"
  qmd_doctor::probe_launchd

  local overall="ok"
  if [[ -z "${QMD_BIN}" ]]
  then
    overall="error"
  elif ((${#QMD_WARNINGS[@]} > 0))
  then
    overall="warn"
  fi

  if ((json_mode == 1))
  then
    qmd_doctor::emit_json "${port}" "${overall}"
  else
    qmd_doctor::emit_text "${overall}"
  fi

  if [[ -z "${QMD_BIN}" ]]
  then
    qmd_doctor::error "qmd binary lookup" "qmd was not found on PATH" "install the attested bottle: ${QMD_DOCTOR_INSTALL}"
    return "${QMD_DOCTOR_EX_UNAVAILABLE}"
  fi
  return 0
}

qmd_doctor::main "$@"
