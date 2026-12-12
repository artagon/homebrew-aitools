#!/bin/bash
# ck-doctor.sh [PROJECT_ROOT] — read-only health report for ck.
#
# Prints one JSON object: the ck on PATH and its version, whether it has
# embedding support (the shared probe: CK_EMBEDDINGS=yes|no when set; else, on
# Darwin, `lipo -archs`: "yes" with arm64, "no" when x86_64 only, because
# upstream builds that target without embeddings and --sem/--hybrid then rank
# with zero vectors, and otherwise "yes"),
# the model cache, and ck --status-json for PROJECT_ROOT when it has an index.
#
# Exit codes: 0 ck runs; 69 no ck; 64 bad usage. Downloads no model and builds
# no index; writes no file. Bash 3.2+; needs jq.
# shellcheck disable=SC2016,SC2310,SC2312

set -euo pipefail

readonly CK_DOCTOR_EX_USAGE=64
readonly CK_DOCTOR_EX_UNAVAILABLE=69
readonly CK_DOCTOR_INSTALL='brew install artagon/aitools/ck'

ck_doctor_script_dir="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd -P)"
readonly CK_DOCTOR_SCRIPT_DIR="${ck_doctor_script_dir}"
# shellcheck source=plugins/artagon-ck/skills/ck-setup/scripts/ck-probe.sh
source "${CK_DOCTOR_SCRIPT_DIR}/ck-probe.sh"

ck_doctor::main()
{
  local root="${1:-${PWD}}" ck="" version="" embeddings="" cache="" models=0 status=null warmup=null
  case "${root}" in
    -h | --help)
      sed -n '2,13p' "${BASH_SOURCE[0]}" | sed 's/^# \{0,1\}//'
      return 0
      ;;
    -*)
      printf 'ck-doctor: unknown option: %s\n' "${root}" >&2
      return "${CK_DOCTOR_EX_USAGE}"
      ;;
    *) ;;
  esac
  if (($# > 1))
  then
    printf 'ck-doctor: takes at most one PROJECT_ROOT\n' >&2
    return "${CK_DOCTOR_EX_USAGE}"
  fi
  if [[ ! -d "${root}" ]]
  then
    printf 'ck-doctor: not a directory: %s\n' "${root}" >&2
    return "${CK_DOCTOR_EX_USAGE}"
  fi
  if ! command -v jq >/dev/null 2>&1
  then
    printf 'ck-doctor: jq is required\n' >&2
    return "${CK_DOCTOR_EX_UNAVAILABLE}"
  fi
  root="$(cd -- "${root}" && pwd -P)"
  warmup="$(
    set -e
    ck::warmup_status "${root}"
  )" || warmup=null
  cache="$(
    set -e
    ck::model_cache
  )"
  models="$(
    set -e
    ck::cache_count
  )" || models=null
  ck="$(command -v ck 2>/dev/null || true)"
  if [[ -n "${ck}" ]]
  then
    version="$("${ck}" --version 2>/dev/null | sed -n 's/^ck \([0-9][0-9.]*\).*/\1/p' | head -n 1)" || version=""
  fi
  if [[ -z "${version}" ]]
  then
    jq -nc --arg fix "${CK_DOCTOR_INSTALL}" --arg cache "${cache}" --argjson models "${models}" --argjson warmup "${warmup}" \
      '{warmup: $warmup, ck: null, embeddings: null, model_cache: {path: $cache, files: $models}, index: null, fix: $fix}'
    printf 'ck-doctor: no working ck on PATH; install it: %s\n' "${CK_DOCTOR_INSTALL}" >&2
    return "${CK_DOCTOR_EX_UNAVAILABLE}"
  fi
  embeddings="$(
    set -e
    ck::embeddings "${ck}"
  )"
  # --status-json reads the index; it neither builds one nor downloads a model.
  if [[ -d "${root}/.ck" || -n "${CK_INDEX_DIR:-}" ]]
  then
    status="$(cd -- "${root}" && "${ck}" --status-json . 2>/dev/null)" || status=null
    jq -e . >/dev/null 2>&1 <<<"${status}" || status=null
  fi
  jq -nc --arg path "${ck}" --arg version "${version}" --arg emb "${embeddings}" --arg cache "${cache}" \
    --argjson models "${models}" --argjson status "${status}" --argjson warmup "${warmup}" \
    '{warmup: $warmup, ck: {path: $path, version: $version}, embeddings: $emb, lanes: (if $emb == "yes" then ["regex", "lex", "sem", "hybrid"] else ["regex", "lex"] end), model_cache: {path: $cache, files: $models}, index: $status}'
}

ck_doctor::main "$@"
