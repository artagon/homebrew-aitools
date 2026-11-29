#!/bin/bash
# Self-contained, fail-open, zero-fork-fast-path index refresh hook for artagon-tgrep.
# Zero external forks on read-only tools and repositories without an existing .tgrep/.
# Never creates a new .tgrep/ index; offloads status/lock/debounce/index to a detached worker.
# Bash 3.2+ and brew style compliant.
# shellcheck disable=SC2310,SC2312

set -uo pipefail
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
    IFS= read -r -d '' -t 0.1 -n 65536 payload 2>/dev/null || true
  else
    IFS= read -r -d '' -t 1 -n 65536 payload 2>/dev/null || true
  fi
fi

# Fast path 1 (0 forks): reject non-mutating PostToolUse calls before any jq/fs work.
if [[ "${event_name}" == "post-tool-use" && -n "${payload}" ]]
then
  case "${payload}" in
    *'"Write"'* | *'"Edit"'* | *'"MultiEdit"'* | *'"NotebookEdit"'* | *'"Bash"'* | *'"Shell"'* | *'"apply_patch"'* | *'"run_command"'* | *'"write_file"'* | *'"edit_file"'* | *'"create_file"'* | *'"delete_file"'* | *'"write_to_file"'* | *'"replace_file_content"'* | *'"multi_replace_file_content"'* | *'"exec_command"'* | *'"execute_command"'* | *'"terminal"'* | *'"WriteFile"'* | *'"StrReplaceFile"'* | *'"write"'* | *'"edit"'* | *'"patch"'* | *'"bash"'* | *'"shell"'* | *\\u*) ;;
    *) exit 0 ;;
  esac
fi

# Fast path 2 (0 forks): extract plain unescaped "cwd":"..." in pure shell; fall back to jq on escapes.
cwd="${PWD:-.}"
if [[ -n "${payload}" ]]
then
  case "${payload}" in
    *'"cwd":"'*)
      rest="${payload#*'"cwd":"'}"
      cand="${rest%%\"*}"
      if [[ -n "${cand}" && "${cand}" != *\\* && -d "${cand}" ]]
      then
        cwd="${cand}"
      elif command -v jq >/dev/null 2>&1
      then
        pcwd="$(jq -r '.cwd // .workspaceRoot // .workspace_root // .projectDir // ""' <<<"${payload}" 2>/dev/null)" || pcwd=""
        [[ -n "${pcwd}" && -d "${pcwd}" ]] && cwd="${pcwd}"
      fi
      ;;
    *'"cwd"'* | *'"workspaceRoot"'* | *'"workspace_root"'* | *'"projectDir"'*)
      if command -v jq >/dev/null 2>&1
      then
        pcwd="$(jq -r '.cwd // .workspaceRoot // .workspace_root // .projectDir // ""' <<<"${payload}" 2>/dev/null)" || pcwd=""
        [[ -n "${pcwd}" && -d "${pcwd}" ]] && cwd="${pcwd}"
      fi
      ;;
    *) ;;
  esac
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

# Exact tool_name verification (pure-shell when plain "tool_name":"...", jq fallback otherwise).
if [[ "${event_name}" == "post-tool-use" && -n "${payload}" ]]
then
  tname=""
  case "${payload}" in
    *'"tool_name":"'*)
      trest="${payload#*'"tool_name":"'}"
      tname="${trest%%\"*}"
      if [[ "${tname}" == *\\* ]]
      then
        tname=""
      fi
      ;;
    *) ;;
  esac
  if [[ -z "${tname}" ]] && command -v jq >/dev/null 2>&1
  then
    tname="$(jq -r '.tool_name // .toolName // .toolCall.name // ""' <<<"${payload}" 2>/dev/null)" || tname=""
  fi
  if [[ -n "${tname}" ]]
  then
    case "${tname}" in
      Write | Edit | MultiEdit | NotebookEdit | apply_patch | WriteFile | StrReplaceFile | write_to_file | replace_file_content | multi_replace_file_content | write_file | edit_file | create_file | delete_file | write | edit | patch | Bash | Shell | run_command | bash | shell | exec_command | execute_command | terminal) ;;
      *) exit 0 ;;
    esac
  fi
fi

tgrep_bin="${TGREP_BIN:-tgrep}"
command -v "${tgrep_bin}" >/dev/null 2>&1 || exit 0

# Mark dirty in foreground (0 forks; refuse symlink).
if [[ "${event_name}" == "post-tool-use" ]]
then
  [[ -L "${tgrep_dir}/.dirty" ]] && exit 0
  printf '%s-%s\n' "$$" "${RANDOM}" >"${tgrep_dir}/.dirty" 2>/dev/null || exit 0
fi

run_refresh() {
  local debounce="${TGREP_REFRESH_DEBOUNCE_SEC:-5}"
  local lock_dir="${tgrep_dir}/.refresh.lock"
  local owner_file="${lock_dir}/owner"
  local now="" last="" owner_line="" owner_pid="" pass=0

  [[ -e "${tgrep_dir}/.indexing" ]] && return 0

  # Skip when a live `tgrep serve` already maintains the in-memory index.
  if "${tgrep_bin}" status "${repo_root}" 2>/dev/null | grep -q '^Server status for '
  then
    return 0
  fi

  now="$(date +%s 2>/dev/null || true)"
  if [[ "${event_name}" == "post-tool-use" && "${now}" =~ ^[0-9]+$ && -f "${tgrep_dir}/.last_refresh" ]]
  then
    IFS= read -r last <"${tgrep_dir}/.last_refresh" 2>/dev/null || true
    if [[ "${last}" =~ ^[0-9]+$ ]] && (((now - last) < debounce))
    then
      return 0
    fi
  fi

  # Acquire per-repo lock; reclaim only when recorded PID is proven dead.
  if ! mkdir -- "${lock_dir}" 2>/dev/null
  then
    if [[ -f "${owner_file}" ]]
    then
      IFS= read -r owner_line <"${owner_file}" 2>/dev/null || true
      owner_pid="${owner_line%% *}"
      if [[ "${owner_pid}" =~ ^[1-9][0-9]*$ ]] && ! kill -0 "${owner_pid}" 2>/dev/null
      then
        rm -f -- "${owner_file}" 2>/dev/null || true
        rmdir -- "${lock_dir}" 2>/dev/null || true
        mkdir -- "${lock_dir}" 2>/dev/null || return 0
      else
        return 0
      fi
    else
      return 0
    fi
  fi

  # Invoked indirectly via `trap release_lock EXIT`.
  # shellcheck disable=SC2329
  release_lock() {
    rm -f -- "${owner_file}" 2>/dev/null || true
    rmdir -- "${lock_dir}" 2>/dev/null || true
  }
  trap release_lock EXIT

  printf '%s %s %s\n' "$$" "${now:-0}" "${RANDOM}" >"${owner_file}" 2>/dev/null || return 0

  while ((pass < 3))
  do
    pass=$((pass + 1))
    : >"${tgrep_dir}/.index-started" 2>/dev/null || true
    (cd -- "${repo_root}" 2>/dev/null && "${tgrep_bin}" index "${repo_root}" >/dev/null 2>&1) || break
    now="$(date +%s 2>/dev/null || true)"
    [[ "${now}" =~ ^[0-9]+$ ]] && printf '%s\n' "${now}" >"${tgrep_dir}/.last_refresh" 2>/dev/null || true
    if [[ ! -f "${tgrep_dir}/.dirty" || "${tgrep_dir}/.index-started" -nt "${tgrep_dir}/.dirty" ]]
    then
      break
    fi
  done
  rm -f -- "${tgrep_dir}/.index-started" 2>/dev/null || true
}

if [[ "${mode}" == "sync" ]]
then
  run_refresh
else
  (
    trap '' HUP PIPE
    run_refresh
  ) </dev/null >/dev/null 2>&1 &
  disown "$!" 2>/dev/null || true
fi
exit 0
