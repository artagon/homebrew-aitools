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
      shift 2
      ;;
    *)
      exit 0
      ;;
  esac
done

# Fast path 2 (0 forks): index directory must already exist (never initializes an index).
if [[ -n "${CK_INDEX_DIR:-}" ]]
then
  [[ -d "${CK_INDEX_DIR}" ]] || exit 0
else
  [[ -d "${root}/.ck" ]] || exit 0
fi

command -v ck >/dev/null 2>&1 || exit 0

# Offload all probes, status verification, debounce, locking, and indexing to a detached worker.
(
  trap '' HUP PIPE
  umask 077

  ck_bin="$(command -v ck 2>/dev/null || true)"
  [[ -n "${ck_bin}" ]] || exit 0
  canon_root="$(cd -P -- "${root}" 2>/dev/null && pwd -P)" || exit 0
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
  [[ -d "${cache_dir}" ]] || exit 0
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
  mkdir -p -- "${state_dir}" 2>/dev/null || exit 0

  # 300-second per-root debounce.
  now="$(date +%s 2>/dev/null || true)"
  [[ "${now}" =~ ^[0-9]+$ ]] || exit 0
  if [[ -f "${state_dir}/last" ]]
  then
    last=""
    IFS= read -r last <"${state_dir}/last" 2>/dev/null || true
    if [[ "${last}" =~ ^[0-9]+$ ]] && (((now - last) < 300))
    then
      exit 0
    fi
  fi

  # Do not reclaim locks when a crash-left reap guard exists.
  [[ ! -d "${state_dir}/reap" ]] || exit 0

  lock_dir="${state_dir}/lock"
  if ! mkdir -- "${lock_dir}" 2>/dev/null
  then
    exit 0
  fi

  # Invoked indirectly via `trap cleanup_lock EXIT`.
  # shellcheck disable=SC2329
  cleanup_lock() {
    rm -f -- "${lock_dir}/pid" "${lock_dir}/owner" "${lock_dir}/ready" 2>/dev/null || true
    rmdir -- "${lock_dir}" 2>/dev/null || true
  }
  trap cleanup_lock EXIT

  printf '%s\n' "$$" >"${lock_dir}/pid" 2>/dev/null || exit 0
  printf '%s\n' "${now}" >"${lock_dir}/ready" 2>/dev/null || exit 0
  printf '%s\n' "${now}" >"${state_dir}/last" 2>/dev/null || true

  cd -- "${canon_root}" 2>/dev/null && "${ck_bin}" --index "${canon_root}" >/dev/null 2>&1 || true
) </dev/null >/dev/null 2>&1 &
disown "$!" 2>/dev/null || true
exit 0
