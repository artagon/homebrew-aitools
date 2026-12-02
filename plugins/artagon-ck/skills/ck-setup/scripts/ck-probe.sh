#!/bin/bash
# Shared read-only CK capability/cache probes. Bash 3.2+; no model/index writes.
# shellcheck disable=SC2016,SC2310,SC2312

# ck::embeddings BINARY: print yes/no using the supported-build contract.
ck::embeddings()
{
  local binary="${1:-}" archs=""
  local -a ck_archs=()
  case "${CK_EMBEDDINGS:-}" in
    yes | no)
      printf '%s\n' "${CK_EMBEDDINGS}"
      return 0
      ;;
    *) ;;
  esac
  if [[ "$(uname -s)" == "Darwin" ]] && command -v lipo >/dev/null 2>&1
  then
    archs="$(lipo -archs "${binary}" 2>/dev/null)" || archs=""
    # Normalize whitespace, including lipo's trailing newline.
    read -r -a ck_archs <<<"${archs}"
    if [[ "${#ck_archs[@]}" -eq 1 && "${ck_archs[0]}" == "x86_64" ]]
    then
      printf 'no\n'
      return 0
    fi
  fi
  printf 'yes\n'
}

# ck::model_cache: print the native model-cache path without reading its files.
ck::model_cache()
{
  printf '%s/ck/models\n' "${XDG_CACHE_HOME:-${HOME}/.cache}"
}

# ck::cache_count: count regular files without following links; errors are nonzero.
ck::cache_count()
{
  local cache="" listing=""
  cache="$(ck::model_cache)"
  if [[ ! -d "${cache}" ]]
  then
    printf '0\n'
    return 0
  fi
  listing="$(find "${cache}" -type f -exec printf '.\n' \; 2>/dev/null)" || return 1
  if [[ -z "${listing}" ]]
  then
    printf '0\n'
  else
    printf '%s\n' "${listing}" | wc -l | tr -d '[:space:]'
    printf '\n'
  fi
}

# ck::cache_ready: success means nonempty cache, not model identity/offline proof.
ck::cache_ready()
{
  local count=""
  count="$(ck::cache_count)" || return 1
  [[ "${count}" =~ ^[0-9]+$ ]] && ((count > 0))
}

# ck::index_exists ROOT: success only for CK's exact canonical-root index.
# --status-json is read-only; malformed/unknown status or missing jq refuses warmup.
ck::index_exists()
{
  local root="$1" status=""
  command -v jq >/dev/null 2>&1 || return 1
  status="$(
    cd -- "${root}" || exit 1
    if [[ -n "${CK_INDEX_DIR:-}" ]]
    then
      [[ -d "${CK_INDEX_DIR}" ]] || exit 1
    else
      [[ -d .ck ]] || exit 1
    fi
    ck --status-json "${root}" 2>/dev/null
  )" || return 1
  jq -e -s --arg root "${root}" \
    'length == 1 and (.[0] | type == "object" and .path == $root and .index_exists == true)' \
    >/dev/null 2>&1 <<<"${status}"
}

# ck::state_dir ROOT: print state path; ROOT must be canonical. Writes nothing.
ck::state_dir()
{
  local root="$1" digest=""
  if command -v shasum >/dev/null 2>&1
  then
    digest="$(printf '%s' "${root}" | shasum -a 256)" || return 1
  else
    digest="$(printf '%s' "${root}" | sha256sum)" || return 1
  fi
  digest="${digest%% *}"
  [[ "${digest}" =~ ^[0-9a-f]{64}$ ]] || return 1
  printf '%s/artagon-ck/%s\n' "${XDG_STATE_HOME:-${HOME}/.local/state}" "${digest}"
}

# ck::warmup_status ROOT: token-free JSON; read state only, never reclaim locks.
ck::warmup_status()
{
  local root="$1" state="" lock=false reap=false pid_state=absent pid="" last=null now=""
  state="$(ck::state_dir "${root}")" || return 1
  [[ ! -d "${state}/lock" ]] || lock=true
  [[ ! -d "${state}/reap" ]] || reap=true
  if [[ "${lock}" == "true" ]]
  then
    pid_state=missing
    if [[ -f "${state}/lock/pid" ]]
    then
      IFS= read -r pid <"${state}/lock/pid" || true
      pid_state=invalid
      if [[ "${pid}" =~ ^[1-9][0-9]{0,9}$ ]]
      then
        pid_state=dead
        if kill -0 "${pid}" 2>/dev/null
        then
          pid_state=live
        fi
      fi
    fi
  fi
  if [[ -f "${state}/last" ]]
  then
    IFS= read -r last <"${state}/last" || true
    [[ "${last}" =~ ^[0-9]{1,10}$ ]] || last=null
  fi
  now="$(date +%s)" || return 1
  jq -nc --arg state "${state}" --arg pid "${pid_state}" --argjson lock "${lock}" \
    --argjson reap "${reap}" --argjson last "${last}" --argjson now "${now}" \
    '{state_path:$state, lock_present:$lock, lock_pid_state:$pid, reap_present:$reap, blocked_recovery:$reap, last_attempt_epoch:$last, debounce_seconds_remaining:(if $last == null then null else ([0,300-($now-$last)]|max) end), recovery:(if $reap then "quiesce all CK warmup processes; follow setup reference before manual recovery" else null end)}'
}
