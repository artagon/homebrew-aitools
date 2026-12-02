#!/bin/bash
# Self-contained, fail-open, zero-fork-fast-path SessionStart warm-up hook for artagon-ck.
# Bash 3.2+ compatible; produces no stdout and always exits 0.
# Off unless ARTAGON_CK_WARMUP=1 and an existing index directory is present.
# All heavy probes, debounce, locking, and `ck --index` run in a detached worker.
# shellcheck disable=SC2310,SC2312

set -uo pipefail
trap '' PIPE

# Fast path 1 (0 forks, 0 stdin wait): opt-in environment guard first.
[[ "${ARTAGON_CK_WARMUP:-}" == "1" ]] || exit 0

root="${PWD:-.}"
root_explicit=0
while [[ $# -gt 0 ]]
do
  case "$1" in
    --event)
      [[ $# -ge 2 ]] || exit 0
      case "$2" in
        session-start | pre-invocation) ;;
        *) exit 0 ;;
      esac
      shift 2
      ;;
    --root)
      [[ $# -ge 2 ]] || exit 0
      root="$2"
      root_explicit=1
      shift 2
      ;;
    *)
      exit 0
      ;;
  esac
done

# Resolve workspace root from hook stdin JSON (`cwd` or `workspacePaths[0]`) when
# `--root` was not passed explicitly (Antigravity and Copilot CLI run plugin hooks
# with PWD=<plugin-root> and pass the workspace path on stdin).
if [[ "${root_explicit}" -eq 0 && ! -t 0 ]]
then
  export LC_ALL=C
  payload=""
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
  if [[ -n "${payload}" ]]
  then
    resolved_root=""
    case "${payload}" in
      *'"cwd":"'*)
        prefix="${payload%%'"cwd":"'*}"
        rest="${payload#*'"cwd":"'}"
        cand="${rest%%\"*}"
        if [[ "${rest}" != *'"cwd":"'* && "${cand}" == /* && "${cand}" != *\\* && "${payload}" != *'"workspacePaths"'* && "${prefix}" != *'"tool_input"'* && "${prefix}" != *'"toolCall"'* && "${prefix}" != *'"toolArgs"'* && -d "${cand}" ]]
        then
          resolved_root="${cand}"
        elif command -v jq >/dev/null 2>&1
        then
          pcwd="$(jq -r '[.cwd, (.workspacePaths? | arrays | .[0]), .workspaceRoot, .workspace_root, .projectDir] | map(select(type == "string" and length > 0)) | first // ""' <<<"${payload}" 2>/dev/null)" || pcwd=""
          [[ -n "${pcwd}" && -d "${pcwd}" ]] && resolved_root="${pcwd}"
        fi
        ;;
      *'"cwd"'* | *'"workspacePaths"'* | *'"workspaceRoot"'* | *'"workspace_root"'* | *'"projectDir"'*)
        if command -v jq >/dev/null 2>&1
        then
          pcwd="$(jq -r '[.cwd, (.workspacePaths? | arrays | .[0]), .workspaceRoot, .workspace_root, .projectDir] | map(select(type == "string" and length > 0)) | first // ""' <<<"${payload}" 2>/dev/null)" || pcwd=""
          [[ -n "${pcwd}" && -d "${pcwd}" ]] && resolved_root="${pcwd}"
        fi
        ;;
      *) ;;
    esac
    [[ -n "${resolved_root}" ]] || exit 0
    root="${resolved_root}"
  fi
fi

# Fast path 2 (0 forks): index directory must already exist (never initializes an index).
if [[ -n "${CK_INDEX_DIR:-}" ]]
then
  case "${CK_INDEX_DIR}" in
    /*) [[ -d "${CK_INDEX_DIR}" ]] || exit 0 ;;
    *) [[ -d "${root}/${CK_INDEX_DIR}" || -d "${CK_INDEX_DIR}" ]] || exit 0 ;;
  esac
else
  [[ -d "${root}/.ck" ]] || exit 0
fi

command -v ck >/dev/null 2>&1 || exit 0

# Offload all probes, status verification, debounce, locking, and indexing to a detached worker.
# Close inherited FDs 3..9 so harness pipes never block on background execution.
(
  trap '' HUP PIPE
  umask 077

  ck_bin="$(command -v ck 2>/dev/null || true)"
  [[ -n "${ck_bin}" ]] || exit 0
  canon_root="$(cd -P -- "${root}" 2>/dev/null && pwd -P)" || exit 0

  # Re-verify relative CK_INDEX_DIR against canonical root.
  if [[ -n "${CK_INDEX_DIR:-}" ]]
  then
    case "${CK_INDEX_DIR}" in
      /*) [[ -d "${CK_INDEX_DIR}" ]] || exit 0 ;;
      *) [[ -d "${canon_root}/${CK_INDEX_DIR}" ]] || exit 0 ;;
    esac
  else
    [[ -d "${canon_root}/.ck" ]] || exit 0
  fi

  command -v jq >/dev/null 2>&1 || exit 0

  # Embedding capability check (honor CK_EMBEDDINGS=yes|no; Darwin x86_64-only lacks embeddings).
  case "${CK_EMBEDDINGS:-}" in
    no) exit 0 ;;
    yes) ;;
    *)
      if [[ "$(uname -s 2>/dev/null || true)" == "Darwin" ]] && command -v lipo >/dev/null 2>&1
      then
        archs="$(lipo -archs "${ck_bin}" 2>/dev/null || true)"
        ck_archs=()
        read -r -a ck_archs <<<"${archs}" || true
        if [[ "${#ck_archs[@]}" -eq 1 && "${ck_archs[0]}" == "x86_64" ]]
        then
          exit 0
        fi
      fi
      ;;
  esac

  # Nonempty model cache required before warm-up.
  cache_dir="${XDG_CACHE_HOME:-${HOME}/.cache}/ck/models"
  [[ -d "${cache_dir}" && ! -L "${cache_dir}" ]] || exit 0
  cache_hit="$(find "${cache_dir}" -type f -print 2>/dev/null | head -n 1 || true)"
  [[ -n "${cache_hit}" ]] || exit 0

  # Confirm canonical-root index exists via read-only --status-json.
  status_json="$(cd -- "${canon_root}" 2>/dev/null && "${ck_bin}" --status-json "${canon_root}" 2>/dev/null || true)"
  jq -e -s --arg root "${canon_root}" \
    'length == 1 and (.[0] | type == "object" and .path == $root and .index_exists == true)' \
    >/dev/null 2>&1 <<<"${status_json}" || exit 0

  # Per-root XDG state directory (outside both index and repo).
  if command -v shasum >/dev/null 2>&1
  then
    digest="$(printf '%s' "${canon_root}" | shasum -a 256 2>/dev/null || true)"
  else
    digest="$(printf '%s' "${canon_root}" | sha256sum 2>/dev/null || true)"
  fi
  digest="${digest%% *}"
  [[ "${digest}" =~ ^[0-9a-f]{64}$ ]] || exit 0

  state_dir="${XDG_STATE_HOME:-${HOME}/.local/state}/artagon-ck/${digest}"
  [[ ! -L "${state_dir}" ]] || exit 0
  mkdir -p -- "${state_dir}" 2>/dev/null || exit 0
  [[ -d "${state_dir}" && ! -L "${state_dir}" ]] || exit 0

  # 300-second per-root debounce.
  now="$(date +%s 2>/dev/null || true)"
  [[ "${now}" =~ ^[0-9]+$ ]] || exit 0
  last_file="${state_dir}/last"
  if [[ -f "${last_file}" && ! -L "${last_file}" && ! -p "${last_file}" ]]
  then
    last=""
    IFS= read -r last <"${last_file}" 2>/dev/null || true
    if [[ "${last}" =~ ^[0-9]+$ ]] && (((now - last) < 300))
    then
      exit 0
    fi
  fi

  # Do not reclaim locks when a crash-left reap guard exists.
  reap_dir="${state_dir}/reap"
  [[ ! -e "${reap_dir}" && ! -L "${reap_dir}" ]] || exit 0

  # Resolve true worker PID ($$ in a Bash 3.2 subshell is the exiting foreground hook PID).
  # Use `exec /bin/bash -c` inside $(...) so PPID is this worker subshell, not an exiting child.
  worker_pid="${BASHPID:-}"
  if [[ -z "${worker_pid}" ]]
  then
    worker_pid="$(exec /bin/bash -c 'printf "%s" "${PPID}"' 2>/dev/null || true)"
  fi
  [[ "${worker_pid}" =~ ^[1-9][0-9]*$ ]] || exit 0

  lock_dir="${state_dir}/lock"
  [[ ! -L "${lock_dir}" ]] || exit 0
  if ! mkdir -- "${lock_dir}" 2>/dev/null
  then
    # Reclaim lock only when recorded PID is proven dead and reap guard can be acquired.
    if [[ -f "${lock_dir}/pid" && ! -L "${lock_dir}/pid" ]]
    then
      old_pid=""
      IFS= read -r old_pid <"${lock_dir}/pid" 2>/dev/null || true
      if [[ "${old_pid}" =~ ^[1-9][0-9]*$ ]] && ! kill -0 "${old_pid}" 2>/dev/null
      then
        if mkdir -- "${reap_dir}" 2>/dev/null
        then
          reap_pid=""
          if [[ -f "${lock_dir}/pid" && ! -L "${lock_dir}/pid" ]]
          then
            IFS= read -r reap_pid <"${lock_dir}/pid" 2>/dev/null || true
          fi
          if [[ "${reap_pid}" =~ ^[1-9][0-9]*$ ]] && ! kill -0 "${reap_pid}" 2>/dev/null
          then
            rm -f -- "${lock_dir}/pid" "${lock_dir}/owner" "${lock_dir}/ready" 2>/dev/null || true
            rmdir -- "${lock_dir}" 2>/dev/null || true
            if ! mkdir -- "${lock_dir}" 2>/dev/null
            then
              rmdir -- "${reap_dir}" 2>/dev/null || true
              exit 0
            fi
            rmdir -- "${reap_dir}" 2>/dev/null || true
          else
            rmdir -- "${reap_dir}" 2>/dev/null || true
            exit 0
          fi
        else
          exit 0
        fi
      else
        exit 0
      fi
    else
      exit 0
    fi
  fi

  ck_lock_held=1
  # Invoked directly and as EXIT trap defense-in-depth (top-level subshell vars only).
  # shellcheck disable=SC2329
  cleanup_ck_lock()
  {
    if [[ "${ck_lock_held:-0}" -eq 1 && -n "${lock_dir:-}" ]]
    then
      rm -f -- "${lock_dir}/pid" "${lock_dir}/owner" "${lock_dir}/ready" 2>/dev/null || true
      rmdir -- "${lock_dir}" 2>/dev/null || true
      ck_lock_held=0
    fi
  }
  trap cleanup_ck_lock EXIT

  [[ ! -L "${lock_dir}/pid" && ! -p "${lock_dir}/pid" ]] || exit 0
  [[ ! -L "${lock_dir}/ready" && ! -p "${lock_dir}/ready" ]] || exit 0
  printf '%s\n' "${worker_pid}" >"${lock_dir}/pid" 2>/dev/null || exit 0
  printf '%s\n' "${now}" >"${lock_dir}/ready" 2>/dev/null || exit 0
  if [[ ! -L "${last_file}" && ! -p "${last_file}" ]]
  then
    printf '%s\n' "${now}" >"${last_file}" 2>/dev/null || true
  fi

  cd -- "${canon_root}" 2>/dev/null && "${ck_bin}" --index "${canon_root}" >/dev/null 2>&1 || true
  cleanup_ck_lock
) </dev/null >/dev/null 2>&1 3>&- 4>&- 5>&- 6>&- 7>&- 8>&- 9>&- &
disown "$!" 2>/dev/null || true
exit 0
