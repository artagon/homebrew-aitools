#!/bin/bash
# Self-contained, fail-open, zero-fork-fast-path index refresh hook for artagon-tgrep.
# Zero external forks on read-only tools and repositories without an existing .tgrep/.
# Never creates a new .tgrep/ index; offloads status/lock/debounce/index to a detached worker.
# Bash 3.2+ and brew style compliant.
# shellcheck disable=SC2310,SC2312

set -uo pipefail
export LC_ALL=C
trap '' PIPE

event_name="post-tool-use"
mode="async"
while [[ $# -gt 0 ]]
do
  case "$1" in
    --event)
      [[ $# -ge 2 ]] || exit 0
      event_name="$2"
      shift 2
      ;;
    --mode)
      [[ $# -ge 2 ]] || exit 0
      mode="$2"
      shift 2
      ;;
    --source)
      [[ $# -ge 2 ]] || exit 0
      shift 2
      ;;
    *)
      shift
      ;;
  esac
done

payload=""
if [[ ! -t 0 ]]
then
  if [[ "${BASH_VERSINFO[0]}" -ge 4 ]]
  then
    IFS= read -r -d '' -t 0.1 -n 65537 payload 2>/dev/null || true
  else
    IFS= read -r -d '' -t 1 -n 65537 payload 2>/dev/null || true
  fi
  if [[ "${#payload}" -ge 65537 ]]
  then
    rest_in="$(head -c 1048576 2>/dev/null || true)"
    payload="${payload}${rest_in}"
  fi
fi

# Fast path 1 (0 forks): reject non-mutating PostToolUse calls before any jq/fs work.
if [[ "${event_name}" == "post-tool-use" && -n "${payload}" ]]
then
  case "${payload}" in
    *'"Write"'* | *'"Edit"'* | *'"MultiEdit"'* | *'"NotebookEdit"'* | *'"Bash"'* | *'"Shell"'* | *'"apply_patch"'* | *'"run_command"'* | *'"run_shell_command"'* | *'"replace"'* | *'"write_file"'* | *'"edit_file"'* | *'"create"'* | *'"create_file"'* | *'"delete_file"'* | *'"write_to_file"'* | *'"replace_file_content"'* | *'"multi_replace_file_content"'* | *'"exec_command"'* | *'"execute_command"'* | *'"terminal"'* | *'"WriteFile"'* | *'"StrReplaceFile"'* | *'"write"'* | *'"edit"'* | *'"patch"'* | *'"bash"'* | *'"shell"'* | *\\u*) ;;
    *) exit 0 ;;
  esac
fi

# Fast path 2 (0 forks): extract plain unescaped top-level "cwd":"..." in pure shell only when unique;
# fall back to jq on escapes, nested tool fields, alternate keys, workspacePaths, or duplicate keys.
cwd="${PWD:-.}"
if [[ -n "${payload}" ]]
then
  resolved_cwd=""
  case "${payload}" in
    *'"cwd":"'*)
      prefix="${payload%%'"cwd":"'*}"
      rest="${payload#*'"cwd":"'}"
      cand="${rest%%\"*}"
      if [[ "${rest}" != *'"cwd":"'* && "${cand}" == /* && "${cand}" != *\\* && "${payload}" != *'"workspacePaths"'* && "${prefix}" != *'"tool_input"'* && "${prefix}" != *'"toolCall"'* && "${prefix}" != *'"toolArgs"'* && -d "${cand}" ]]
      then
        resolved_cwd="${cand}"
      elif command -v jq >/dev/null 2>&1
      then
        pcwd="$(jq -r '[.cwd, (.workspacePaths? | arrays | .[0]), .workspaceRoot, .workspace_root, .projectDir] | map(select(type == "string" and length > 0)) | first // ""' <<<"${payload}" 2>/dev/null)" || pcwd=""
        [[ -n "${pcwd}" && -d "${pcwd}" ]] && resolved_cwd="${pcwd}"
      fi
      ;;
    *'"cwd"'* | *'"workspacePaths"'* | *'"workspaceRoot"'* | *'"workspace_root"'* | *'"projectDir"'*)
      if command -v jq >/dev/null 2>&1
      then
        pcwd="$(jq -r '[.cwd, (.workspacePaths? | arrays | .[0]), .workspaceRoot, .workspace_root, .projectDir] | map(select(type == "string" and length > 0)) | first // ""' <<<"${payload}" 2>/dev/null)" || pcwd=""
        [[ -n "${pcwd}" && -d "${pcwd}" ]] && resolved_cwd="${pcwd}"
      fi
      ;;
    *) ;;
  esac
  [[ -n "${resolved_cwd}" ]] || exit 0
  cwd="${resolved_cwd}"
fi

# Fast path 3 (0 forks): pure-shell upward .tgrep walk (never creates a missing index).
dir="${cwd}"
repo_root=""
while [[ -n "${dir}" ]]
do
  if [[ -d "${dir}/.tgrep" && ! -L "${dir}/.tgrep" ]]
  then
    repo_root="${dir}"
    break
  fi
  [[ "${dir}" == "/" ]] && break
  parent="${dir%/*}"
  [[ -n "${parent}" ]] || parent="/"
  [[ "${parent}" == "${dir}" ]] && break
  dir="${parent}"
done
[[ -n "${repo_root}" ]] || exit 0
tgrep_dir="${repo_root}/.tgrep"

# Fast path 4 (0 forks): already indexing -> skip immediately.
[[ -e "${tgrep_dir}/.indexing" ]] && exit 0

# Exact tool_name verification (pure-shell only when top-level "tool_name":"..." is unique and unescaped).
if [[ "${event_name}" == "post-tool-use" && -n "${payload}" ]]
then
  tname=""
  case "${payload}" in
    *'"tool_name":"'*)
      tprefix="${payload%%'"tool_name":"'*}"
      trest="${payload#*'"tool_name":"'}"
      if [[ "${trest}" != *'"tool_name":"'* && "${payload}" != *'"toolName"'* && "${payload}" != *'"toolCall"'* && "${tprefix}" != *'"tool_input"'* && "${tprefix}" != *'"toolArgs"'* ]]
      then
        tname="${trest%%\"*}"
        if [[ "${tname}" == *\\* ]]
        then
          tname=""
        fi
      fi
      ;;
    *) ;;
  esac
  if [[ -z "${tname}" ]] && command -v jq >/dev/null 2>&1
  then
    tname="$(jq -r '[.tool_name, .toolName, .toolCall.name?] | map(select(type == "string" and length > 0)) | first // ""' <<<"${payload}" 2>/dev/null)" || tname=""
  fi
  if [[ -n "${tname}" ]]
  then
    case "${tname}" in
      Write | Edit | MultiEdit | NotebookEdit | apply_patch | WriteFile | StrReplaceFile | write_to_file | replace_file_content | multi_replace_file_content | replace | write_file | edit_file | create | create_file | delete_file | write | edit | patch | Bash | Shell | run_command | run_shell_command | bash | shell | exec_command | execute_command | terminal) ;;
      *) exit 0 ;;
    esac
  fi
fi

tgrep_bin="${TGREP_BIN:-tgrep}"
command -v "${tgrep_bin}" >/dev/null 2>&1 || exit 0

# Mark dirty in foreground (0 forks; refuse symlink or FIFO).
if [[ "${event_name}" == "post-tool-use" ]]
then
  [[ ! -L "${tgrep_dir}/.dirty" && ! -p "${tgrep_dir}/.dirty" ]] || exit 0
  printf '%s-%s\n' "$$" "${RANDOM}" >"${tgrep_dir}/.dirty" 2>/dev/null || exit 0
fi

# Non-local lock state so EXIT trap never references out-of-scope locals under set -u.
TGREP_LOCK_DIR=""
TGREP_OWNER_FILE=""
TGREP_LOCK_HELD=0

# Invoked explicitly before run_refresh returns and as EXIT trap defense-in-depth.
# shellcheck disable=SC2329
release_tgrep_lock()
{
  if [[ "${TGREP_LOCK_HELD:-0}" -eq 1 && -n "${TGREP_LOCK_DIR:-}" ]]
  then
    rm -f -- "${TGREP_OWNER_FILE}" 2>/dev/null || true
    rmdir -- "${TGREP_LOCK_DIR}" 2>/dev/null || true
    TGREP_LOCK_HELD=0
  fi
}

run_refresh()
{
  local debounce="${TGREP_REFRESH_DEBOUNCE_SEC:-5}"
  local lock_dir="${tgrep_dir}/.refresh.lock"
  local reap_dir="${tgrep_dir}/.refresh.reap"
  local owner_file="${lock_dir}/owner"
  local last_file="${tgrep_dir}/.last_refresh"
  local dirty_file="${tgrep_dir}/.dirty"
  local now="" last="" owner_line="" owner_pid="" worker_pid=""
  local reap_line="" reap_pid=""
  local dirty_before="" dirty_after="" pass=0

  [[ -e "${tgrep_dir}/.indexing" ]] && return 0

  # Skip when a live `tgrep serve` already maintains the in-memory index.
  # Drain the full response so pipefail observes the status command's exit code.
  if "${tgrep_bin}" status "${repo_root}" 2>/dev/null | grep '^Server status for ' >/dev/null
  then
    return 0
  fi

  now="$(date +%s 2>/dev/null || true)"
  if [[ "${event_name}" == "post-tool-use" && "${now}" =~ ^[0-9]+$ && -f "${last_file}" && ! -L "${last_file}" && ! -p "${last_file}" ]]
  then
    IFS= read -r last <"${last_file}" 2>/dev/null || true
    if [[ "${last}" =~ ^[0-9]+$ ]] && (((now - last) < debounce))
    then
      return 0
    fi
  fi

  # Do not reclaim locks when a crash-left reap guard exists.
  [[ ! -e "${reap_dir}" && ! -L "${reap_dir}" ]] || return 0

  # Resolve true worker PID ($$ in a Bash 3.2 subshell is the exiting foreground hook PID).
  # Use `exec /bin/bash -c` inside $(...) so PPID is this worker subshell, not an exiting child.
  worker_pid="${BASHPID:-}"
  if [[ -z "${worker_pid}" ]]
  then
    worker_pid="$(exec /bin/bash -c 'printf "%s" "${PPID}"' 2>/dev/null || true)"
  fi
  [[ "${worker_pid}" =~ ^[1-9][0-9]*$ ]] || return 0

  # Acquire per-repo lock; reclaim only when recorded PID is proven dead under reap guard.
  [[ ! -L "${lock_dir}" ]] || return 0
  if ! mkdir -- "${lock_dir}" 2>/dev/null
  then
    if [[ -f "${owner_file}" && ! -L "${owner_file}" ]]
    then
      IFS= read -r owner_line <"${owner_file}" 2>/dev/null || true
      owner_pid="${owner_line%% *}"
      if [[ "${owner_pid}" =~ ^[1-9][0-9]*$ ]] && ! kill -0 "${owner_pid}" 2>/dev/null
      then
        if mkdir -- "${reap_dir}" 2>/dev/null
        then
          if [[ -f "${owner_file}" && ! -L "${owner_file}" ]]
          then
            IFS= read -r reap_line <"${owner_file}" 2>/dev/null || true
            reap_pid="${reap_line%% *}"
          fi
          if [[ "${reap_pid}" =~ ^[1-9][0-9]*$ ]] && ! kill -0 "${reap_pid}" 2>/dev/null
          then
            rm -f -- "${owner_file}" 2>/dev/null || true
            rmdir -- "${lock_dir}" 2>/dev/null || true
            if ! mkdir -- "${lock_dir}" 2>/dev/null
            then
              rmdir -- "${reap_dir}" 2>/dev/null || true
              return 0
            fi
            rmdir -- "${reap_dir}" 2>/dev/null || true
          else
            rmdir -- "${reap_dir}" 2>/dev/null || true
            return 0
          fi
        else
          return 0
        fi
      else
        return 0
      fi
    else
      return 0
    fi
  fi

  TGREP_LOCK_DIR="${lock_dir}"
  TGREP_OWNER_FILE="${owner_file}"
  TGREP_LOCK_HELD=1
  trap release_tgrep_lock EXIT

  if [[ -L "${owner_file}" || -p "${owner_file}" ]]
  then
    release_tgrep_lock
    return 0
  fi
  if ! printf '%s %s %s\n' "${worker_pid}" "${now:-0}" "${RANDOM}" >"${owner_file}" 2>/dev/null
  then
    release_tgrep_lock
    return 0
  fi

  while ((pass < 3))
  do
    pass=$((pass + 1))
    dirty_before=""
    if [[ -f "${dirty_file}" && ! -L "${dirty_file}" && ! -p "${dirty_file}" ]]
    then
      IFS= read -r dirty_before <"${dirty_file}" 2>/dev/null || true
    fi
    (cd -- "${repo_root}" 2>/dev/null && "${tgrep_bin}" index "${repo_root}" >/dev/null 2>&1) || break
    now="$(date +%s 2>/dev/null || true)"
    if [[ "${now}" =~ ^[0-9]+$ && ! -L "${last_file}" && ! -p "${last_file}" ]]
    then
      printf '%s\n' "${now}" >"${last_file}" 2>/dev/null || true
    fi
    dirty_after=""
    if [[ -f "${dirty_file}" && ! -L "${dirty_file}" && ! -p "${dirty_file}" ]]
    then
      IFS= read -r dirty_after <"${dirty_file}" 2>/dev/null || true
    fi
    if [[ -z "${dirty_after}" || "${dirty_after}" == "${dirty_before}" ]]
    then
      break
    fi
  done

  release_tgrep_lock
}

if [[ "${mode}" == "sync" ]]
then
  run_refresh
else
  (
    trap '' HUP PIPE
    run_refresh
  ) </dev/null >/dev/null 2>&1 3>&- 4>&- 5>&- 6>&- 7>&- 8>&- 9>&- &
  disown "$!" 2>/dev/null || true
fi
exit 0
