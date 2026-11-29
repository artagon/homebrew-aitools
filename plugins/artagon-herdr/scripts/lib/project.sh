#!/bin/bash
#
# project.sh — read-only project-root discovery shared by repository launchers.
# shellcheck disable=SC2310,SC2312

if [[ "${BASH_SOURCE[0]}" == "${0}" ]]
then
  printf 'project.sh: source this file, do not execute\n' >&2
  exit 64
fi

# Idempotent source: re-sourcing must not redefine readonly state or fail.
# An inherited environment variable alone is not proof that this shell loaded
# the public function.
if [[ "${PROJECT_LIB_LOADED:-}" == "1" ]] &&
   declare -F project::root >/dev/null 2>&1
then
  # shellcheck disable=SC2317  # This file is sourced; re-source reaches return.
  return 0 2>/dev/null || true
fi
readonly PROJECT_LIB_LOADED=1

# project::root — print the physical root for a project-containing directory.
# Args: optional existing start directory; defaults to PWD.
# Returns: 0 and exactly one absolute path, or 64 with a sanitized diagnostic.
# Side effects: none.
project::root() {
  local start_dir=""
  local canonical_start=""
  local git_root=""
  local canonical_git_root=""
  local current=""
  local parent=""
  local marker=""
  local -a sentinel_markers=(.project-root .git .hg .svn)
  local -a file_markers=(
    openspec/config.yaml
    pom.xml
    settings.gradle
    settings.gradle.kts
    package.json
    pyproject.toml
    Cargo.toml
    go.mod
    WORKSPACE
    WORKSPACE.bazel
    MODULE.bazel
  )

  if (($# == 0))
  then
    start_dir="${PWD:-.}"
  else
    start_dir="$1"
  fi

  if [[ ! -d "${start_dir}" ]]
  then
    printf 'project::root: error: start directory is not accessible\n' >&2
    return 64
  fi
  if ! canonical_start="$(
     cd -P -- "${start_dir}" 2>/dev/null && pwd -P
     )"
  then
    printf 'project::root: error: start directory is not accessible\n' >&2
    return 64
  fi

  if command -v git >/dev/null 2>&1
  then
    if git_root="$(
       unset GIT_DIR GIT_WORK_TREE
       command git -C "${canonical_start}" rev-parse --show-toplevel 2>/dev/null
       )"
    then
      if [[ -d "${git_root}" ]] && canonical_git_root="$(
         cd -P -- "${git_root}" 2>/dev/null && pwd -P
         )"
      then
        printf '%s\n' "${canonical_git_root}"
        return 0
      fi
    fi
  fi

  current="${canonical_start}"
  while :
  do
    for marker in "${sentinel_markers[@]}"
    do
      if [[ -e "${current}/${marker}" ]]
      then
        printf '%s\n' "${current}"
        return 0
      fi
    done
    for marker in "${file_markers[@]}"
    do
      if [[ -f "${current}/${marker}" ]]
      then
        printf '%s\n' "${current}"
        return 0
      fi
    done

    [[ "${current}" == "/" ]] && break
    parent="${current%/*}"
    [[ -n "${parent}" ]] || parent="/"
    current="${parent}"
  done

  printf '%s\n' "${canonical_start}"
}
