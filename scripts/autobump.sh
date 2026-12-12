#!/usr/bin/env bash
# Bump tap formulae that lag their upstream release; see docs/agent-context.md.
#
# Each formula's livecheck block finds the latest release. A bump points every
# url that names the current version at the new one and recomputes the sha256
# on the next line, so single-url and per-platform formulae bump the same way.
# A new upstream version drops any formula revision. A bump of the Java grammar
# also bumps the revision of each formula that compiles the grammar in.
#
# Usage: autobump.sh check [formula...]          list formulae with a newer release
#        autobump.sh write [formula...]          write the bumps, without Git
#        autobump.sh pr [--base BRANCH] [formula...]  open one pull request per bump (CI)
#        autobump.sh rewrite FILE OLD NEW        print FILE bumped from OLD to NEW
#        autobump.sh sync-lock LOCKFILE FORMULA NEW  update LOCKFILE entries from FORMULA
#        autobump.sh sync-plugins [--base BRANCH] [formula...]  refresh artagon-plugins pin + revision
#
# Runs on macOS Bash 3.2 and Bash 5. Needs brew, jq, curl, shasum or sha256sum,
# and, for `pr`, git and gh.
set -euo pipefail

tap="artagon/aitools"
script_dir="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd -P)"
script_base="$(basename "${BASH_SOURCE[0]}")"
script_path="${script_dir}/${script_base}"
default_repo="$(cd "${script_dir}/.." && pwd -P)"
repo="${AUTOBUMP_REPO:-${default_repo}}"
formula_dir="${repo}/Formula"
lockfile_default="${repo}/versions/aitools-lock.json"
plugins_fetch_prefix="${AUTOBUMP_PLUGINS_FETCH_PREFIX:-https://github.com/artagon/homebrew-aitools/archive}"
grammar="tree-sitter-java-valhalla"
cached_plugins_pin_sha=""
cached_plugins_tarball_sha256=""
pin_refreshed=0
plugins_target_sha=""

# Upstream controls tag names; they become branch names, URLs, and commit messages.
formula_name_re='^[a-z0-9][a-z0-9@._+-]*$'
version_re='^[0-9][0-9A-Za-z.+_-]{0,63}$'
version_line_re='^([[:space:]]*)version "([^"]+)"$'
url_re='^([[:space:]]*)url "([^"]+)"$'
sha_re='^([[:space:]]*)sha256 "[0-9a-f]{64}"$'
revision_re='^  revision ([0-9]+)$'
license_re='^  license ("[^"]*"|:[a-z_]+|(any|all)_of: .+)$'
hash_re='^[0-9a-f]{64}$'
commit_sha_re='^[0-9a-f]{40}$'
plugins_url_re='^[[:space:]]*url "https://github\.com/artagon/homebrew-aitools/archive/([0-9a-f]{40})\.tar\.gz"$'

die()
{
  printf 'autobump: %s\n' "$*" >&2
  exit 1
}

usage()
{
  cat >&2 <<'EOF'
usage: autobump.sh check [formula...]
       autobump.sh write [formula...]
       autobump.sh pr [--base BRANCH] [formula...]
       autobump.sh rewrite FILE OLD NEW
       autobump.sh sync-lock LOCKFILE FORMULA NEW
       autobump.sh sync-plugins [--base BRANCH] [formula...]
EOF
  exit 2
}

sha256_of()
{
  if command -v shasum >/dev/null 2>&1
  then
    curl -fsSL --retry 3 --user-agent artagon-aitools-autobump "$1" | shasum -a 256 | awk '{ print $1 }'
  else
    curl -fsSL --retry 3 --user-agent artagon-aitools-autobump "$1" | sha256sum | awk '{ print $1 }'
  fi
}

# Resolve content-addressed files.pythonhosted.org URLs through the PyPI JSON API.
resolve_pypi_url()
{
  local orig_url="$1" old="$2" new="$3"
  local filename="" target_filename="" dist_name="" resolved=""
  filename="${orig_url##*/}"
  target_filename="${filename//${old}/${new}}"
  dist_name="${filename%%-*}"
  dist_name="${dist_name//_/-}"
  resolved="$(
    curl -fsSL --retry 3 --user-agent artagon-aitools-autobump "https://pypi.org/pypi/${dist_name}/${new}/json" |
      jq -r --arg fn "${target_filename}" '.urls[] | select(.filename == $fn) | .url' |
      head -n 1
  )"
  [[ -n "${resolved}" ]] || die "could not resolve PyPI artifact ${target_filename} for ${dist_name} ${new}"
  printf '%s\n' "${resolved}"
}

# Print FILE with every url that names OLD moved to NEW and the sha256 after it refreshed.
bump_text()
{
  local file="$1" old="$2" new="$3" line indent orig_url new_url pending="" changed=0 dropped=0
  local pypi_re='^https://files\.pythonhosted\.org/packages/'
  # Versions hold no glob or `&` characters, so the substitution below is literal
  # in Bash 3.2 and 5 alike.
  [[ "${old}" =~ ${version_re} ]] || die "unexpected version: ${old}"
  [[ "${new}" =~ ${version_re} ]] || die "unexpected version: ${new}"
  while IFS= read -r line || [[ -n "${line}" ]]
  do
    if [[ -n "${pending}" ]]
    then
      if [[ "${line}" =~ ${version_line_re} ]] && [[ "${BASH_REMATCH[2]}" == "${old}" ]]
      then
        printf '%sversion "%s"\n' "${BASH_REMATCH[1]}" "${new}"
        continue
      fi
      [[ "${line}" =~ ${sha_re} ]] || die "no sha256 line after a url naming ${old} in ${file}"
      printf '%ssha256 "%s"\n' "${BASH_REMATCH[1]}" "${pending}"
      pending=""
      continue
    fi
    if [[ "${line}" =~ ${url_re} ]] && [[ "${BASH_REMATCH[2]}" == *"${old}"* ]]
    then
      indent="${BASH_REMATCH[1]}"
      orig_url="${BASH_REMATCH[2]}"
      if [[ "${orig_url}" =~ ${pypi_re} ]]
      then
        new_url="$(
          set -e
          resolve_pypi_url "${orig_url}" "${old}" "${new}"
        )"
      else
        new_url="${orig_url//${old}/${new}}"
      fi
      pending="$(
        set -e
        sha256_of "${new_url}"
      )"
      [[ "${pending}" =~ ${hash_re} ]] || die "could not hash ${new_url}"
      printf '%surl "%s"\n' "${indent}" "${new_url}"
      changed=$((changed + 1))
      continue
    fi
    if [[ "${dropped}" -eq 0 ]] && [[ "${line}" =~ ${revision_re} ]]
    then
      dropped=1
      continue
    fi
    if [[ "${line}" =~ ${version_line_re} ]] && [[ "${BASH_REMATCH[2]}" == "${old}" ]]
    then
      printf '%sversion "%s"\n' "${BASH_REMATCH[1]}" "${new}"
      continue
    fi
    printf '%s\n' "${line}"
  done <"${file}"
  [[ -z "${pending}" ]] || die "no sha256 line after a url naming ${old} in ${file}"
  [[ "${changed}" -gt 0 ]] || die "no url names version ${old} in ${file}"
}

# Print FILE with its revision incremented, or with `revision 1` added after its license.
bump_revision()
{
  local file="$1" line done=0 had_revision=0
  if grep -Eq "${revision_re}" "${file}"
  then
    had_revision=1
  fi
  while IFS= read -r line || [[ -n "${line}" ]]
  do
    if [[ "${had_revision}" -eq 1 ]] && [[ "${done}" -eq 0 ]] && [[ "${line}" =~ ${revision_re} ]]
    then
      printf '  revision %d\n' "$((BASH_REMATCH[1] + 1))"
      done=1
      continue
    fi
    printf '%s\n' "${line}"
    if [[ "${had_revision}" -eq 0 ]] && [[ "${done}" -eq 0 ]] && [[ "${line}" =~ ${license_re} ]]
    then
      printf '  revision 1\n'
      done=1
    fi
  done <"${file}"
  [[ "${done}" -eq 1 ]] || die "no license line in ${file} to place a revision after"
}

# Print the formulae a bump of NAME changes: the formula, and its dependents for the grammar.
affected()
{
  printf '%s\n' "$1"
  if [[ "$1" == "${grammar}" ]]
  then
    printf '%s\n' ast-grep-valhalla ripwire
  fi
}

# Run COMMAND... and write its output over FILE.
replace_with()
{
  local file="$1"
  shift
  "$@" >"${file}.autobump"
  mv "${file}.autobump" "${file}"
}

# Co-update versions/aitools-lock.json entries for a present tracked formula
# (covers multi-platform binary formulae like br/bd/agent-mail and acli guest musl resources).
sync_lockfile_for_formula()
{
  local lock_path="$1" formula_file="$2" new_ver="$3" pkg="" rows_json=""
  [[ -f "${lock_path}" ]] || return 0
  [[ "${new_ver}" =~ ${version_re} ]] || die "unexpected version: ${new_ver}"
  pkg="$(basename "${formula_file}" .rb)"

  if ! jq -e --arg p "${pkg}" '(.artifacts | type) == "array" and any(.artifacts[]; .package == $p and .status == "present")' "${lock_path}" >/dev/null
  then
    return 0
  fi

  rows_json="$(
    awk -f "${script_dir}/lib/extract-formula-artifacts.awk" "${formula_file}" |
      jq -R -s 'split("\n") | map(select(length > 0) | split("\t")) | map({artifact_role: .[0], platform: .[1], resource: .[2], url: .[3], sha256: .[4]})'
  )"
  [[ -n "${rows_json}" ]] || die "could not extract lock rows from ${formula_file}"

  jq --arg pkg "${pkg}" --arg ver "${new_ver}" --argjson rows "${rows_json}" -f "${script_dir}/lib/sync-aitools-lock.jq" "${lock_path}" >"${lock_path}.autobump"
  mv "${lock_path}.autobump" "${lock_path}"
}

# Print FILE with url and sha256 updated strictly inside `resource "artagon-plugins" do ... end`.
rewrite_artagon_plugins_resource()
{
  local file="$1" new_pin_sha="$2" new_sha256="$3"
  local line="" in_block=0 saw_block=0 updated_url=0 updated_sha=0
  local target_url="https://github.com/artagon/homebrew-aitools/archive/${new_pin_sha}.tar.gz"
  [[ "${new_pin_sha}" =~ ${commit_sha_re} ]] || die "unexpected commit sha: ${new_pin_sha}"
  [[ "${new_sha256}" =~ ${hash_re} ]] || die "unexpected sha256: ${new_sha256}"
  while IFS= read -r line || [[ -n "${line}" ]]
  do
    if [[ "${in_block}" -eq 0 ]] && [[ "${line}" == '  resource "artagon-plugins" do' ]]
    then
      in_block=1
      saw_block=1
      printf '%s\n' "${line}"
      continue
    fi
    if [[ "${in_block}" -eq 1 ]]
    then
      if [[ "${line}" == '  end' ]]
      then
        if [[ "${updated_url}" -ne 1 ]] || [[ "${updated_sha}" -ne 1 ]]
        then
          die "incomplete resource \"artagon-plugins\" stanza in ${file}"
        fi
        in_block=0
        printf '%s\n' "${line}"
        continue
      fi
      if [[ "${line}" =~ ${url_re} ]]
      then
        printf '%surl "%s"\n' "${BASH_REMATCH[1]}" "${target_url}"
        updated_url=1
        continue
      fi
      if [[ "${line}" =~ ${sha_re} ]]
      then
        printf '%ssha256 "%s"\n' "${BASH_REMATCH[1]}" "${new_sha256}"
        updated_sha=1
        continue
      fi
    fi
    printf '%s\n' "${line}"
  done <"${file}"
  if [[ "${saw_block}" -ne 1 ]] || [[ "${in_block}" -ne 0 ]]
  then
    die "unterminated or missing resource \"artagon-plugins\" block in ${file}"
  fi
}

# Refresh `resource "artagon-plugins"` in FILE to origin/BASE when its referenced
# `plugins/<p>` tree drifted from the pinned commit. Caches the archive sha256 once per run.
refresh_artagon_plugins_pin()
{
  local file="$1" base="${2:-main}" require_git="${3:-0}"
  local line="" in_block=0 pin_sha="" base_sha="" formula_name="" mapped=""
  local plugin_refs_raw="" ref="" plugin_name="" pin_tree="" base_tree="" needs_refresh=0

  pin_refreshed=0
  plugins_target_sha=""

  if ! grep -Eq '^  resource "artagon-plugins" do$' "${file}"
  then
    return 0
  fi

  while IFS= read -r line || [[ -n "${line}" ]]
  do
    if [[ "${in_block}" -eq 0 ]] && [[ "${line}" == '  resource "artagon-plugins" do' ]]
    then
      in_block=1
      continue
    fi
    if [[ "${in_block}" -eq 1 ]]
    then
      if [[ "${line}" == '  end' ]]
      then
        break
      fi
      if [[ "${line}" =~ ${plugins_url_re} ]]
      then
        pin_sha="${BASH_REMATCH[1]}"
      fi
    fi
  done <"${file}"
  [[ "${pin_sha}" =~ ${commit_sha_re} ]] ||
    die "resource \"artagon-plugins\" must pin a 40-hex archive URL in ${file}"

  if ! git -C "${repo}" rev-parse --is-inside-work-tree >/dev/null 2>&1
  then
    if [[ "${require_git}" -eq 1 ]]
    then
      die "sync-plugins requires a git work tree at ${repo}"
    fi
    return 0
  fi

  if git -C "${repo}" rev-parse --verify --quiet "refs/remotes/origin/${base}^{commit}" >/dev/null 2>&1
  then
    base_sha="$(git -C "${repo}" rev-parse "refs/remotes/origin/${base}^{commit}")"
  elif git -C "${repo}" rev-parse --verify --quiet "refs/heads/${base}^{commit}" >/dev/null 2>&1
  then
    base_sha="$(git -C "${repo}" rev-parse "refs/heads/${base}^{commit}")"
  else
    if [[ "${require_git}" -eq 1 ]]
    then
      die "cannot resolve base ref '${base}' (checked origin/${base} and ${base}) in ${repo}"
    fi
    return 0
  fi
  [[ "${base_sha}" =~ ${commit_sha_re} ]] || die "unexpected base commit sha: ${base_sha}"

  formula_name="$(basename "${file}" .rb)"
  case "${formula_name}" in
    ast-grep-valhalla) mapped="artagon-ast-grep" ;;
    fff-mcp) mapped="artagon-fff" ;;
    minijinja-cli | python-minijinja) mapped="artagon-minijinja" ;;
    *) mapped="artagon-${formula_name}" ;;
  esac

  plugin_refs_raw="$(grep -Eo 'plugins/artagon-[a-z0-9-]+' "${file}" 2>/dev/null || true)"
  if [[ -z "${plugin_refs_raw}" ]]
  then
    plugin_refs_raw="plugins/${mapped}"
  fi

  while IFS= read -r ref
  do
    [[ -n "${ref}" ]] || continue
    plugin_name="${ref#plugins/}"
    base_tree="$(git -C "${repo}" rev-parse --verify --quiet "${base_sha}:plugins/${plugin_name}" 2>/dev/null || true)"
    [[ -n "${base_tree}" ]] || continue
    pin_tree="$(git -C "${repo}" rev-parse --verify --quiet "${pin_sha}:plugins/${plugin_name}" 2>/dev/null || true)"
    if [[ "${pin_tree}" != "${base_tree}" ]] || ! git -C "${repo}" merge-base --is-ancestor "${pin_sha}" "${base_sha}" 2>/dev/null
    then
      needs_refresh=1
      break
    fi
  done <<<"${plugin_refs_raw}"

  if [[ "${needs_refresh}" -eq 0 ]]
  then
    return 0
  fi

  if [[ "${cached_plugins_pin_sha}" != "${base_sha}" ]] || [[ -z "${cached_plugins_tarball_sha256}" ]]
  then
    cached_plugins_tarball_sha256="$(
      set -e
      sha256_of "${plugins_fetch_prefix}/${base_sha}.tar.gz"
    )"
    [[ "${cached_plugins_tarball_sha256}" =~ ${hash_re} ]] ||
      die "could not hash artagon-plugins archive for ${base_sha}"
    cached_plugins_pin_sha="${base_sha}"
  fi

  replace_with "${file}" rewrite_artagon_plugins_resource "${file}" "${base_sha}" "${cached_plugins_tarball_sha256}"
  pin_refreshed=1
  plugins_target_sha="${base_sha}"
}

# Refresh `resource "artagon-plugins"` + bump `revision` on demand for [formula...].
sync_plugins_cmd()
{
  local base="main" f="" name=""
  local -a targets=()
  local -a formula_files=()
  if [[ "${1:-}" == "--base" ]]
  then
    [[ "$#" -ge 2 ]] || usage
    base="$2"
    shift 2
  fi

  if [[ "$#" -gt 0 ]]
  then
    for name in "$@"
    do
      name="${name#"${tap}/"}"
      name="${name#Formula/}"
      name="${name%.rb}"
      [[ "${name}" =~ ${formula_name_re} ]] || die "invalid formula name: ${name}"
      [[ -f "${formula_dir}/${name}.rb" ]] || die "unknown formula: ${name}"
      if ! grep -Eq '^  resource "artagon-plugins" do$' "${formula_dir}/${name}.rb"
      then
        die "${name} does not declare resource \"artagon-plugins\""
      fi
      targets+=("${name}")
    done
  else
    shopt -s nullglob
    formula_files=("${formula_dir}"/*.rb)
    shopt -u nullglob
    for f in ${formula_files[@]+"${formula_files[@]}"}
    do
      if grep -Eq '^  resource "artagon-plugins" do$' "${f}"
      then
        targets+=("$(basename "${f}" .rb)")
      fi
    done
  fi

  if ! git -C "${repo}" rev-parse --is-inside-work-tree >/dev/null 2>&1
  then
    die "sync-plugins requires a git work tree at ${repo}"
  fi
  if ! git -C "${repo}" rev-parse --verify --quiet "refs/remotes/origin/${base}^{commit}" >/dev/null 2>&1 && ! git -C "${repo}" rev-parse --verify --quiet "refs/heads/${base}^{commit}" >/dev/null 2>&1
  then
    die "cannot resolve base ref '${base}' (checked origin/${base} and ${base}) in ${repo}"
  fi

  for name in ${targets[@]+"${targets[@]}"}
  do
    refresh_artagon_plugins_pin "${formula_dir}/${name}.rb" "${base}" 1
    if [[ "${pin_refreshed}" -eq 1 ]]
    then
      replace_with "${formula_dir}/${name}.rb" bump_revision "${formula_dir}/${name}.rb"
      printf '%s: artagon-plugins -> %s\n' "${name}" "${plugins_target_sha}"
    fi
  done
}

# Write the bump for NAME into the working tree.
apply_bump()
{
  local name="$1" old="$2" new="$3" base="${4:-main}" formula affected_names
  affected_names="$(
    set -e
    affected "${name}"
  )"
  while IFS= read -r formula
  do
    if [[ "${formula}" == "${name}" ]]
    then
      replace_with "${formula_dir}/${formula}.rb" bump_text "${formula_dir}/${formula}.rb" "${old}" "${new}"
      refresh_artagon_plugins_pin "${formula_dir}/${formula}.rb" "${base}"
      sync_lockfile_for_formula "${lockfile_default}" "${formula_dir}/${formula}.rb" "${new}"
    else
      replace_with "${formula_dir}/${formula}.rb" bump_revision "${formula_dir}/${formula}.rb"
      refresh_artagon_plugins_pin "${formula_dir}/${formula}.rb" "${base}"
    fi
  done <<<"${affected_names}"
}

# Print "name<TAB>current<TAB>latest" for each formula with a newer upstream release.
outdated()
{
  local json name old new
  local -a targets=(--tap "${tap}")
  if [[ "$#" -gt 0 ]]
  then
    targets=()
    for name in "$@"
    do
      targets+=("${tap}/${name}")
    done
  fi
  json="$(brew livecheck --formula --json --quiet --newer-only "${targets[@]}")"
  printf '%s' "${json:-[]}" | jq -r '.[] | select(.status == "error") | "livecheck error: \(.)"' >&2
  printf '%s' "${json:-[]}" |
    jq -r '.[] | select(.version.outdated == true)
           | [(.formula | split("/") | last), .version.current, .version.latest] | @tsv' |
    while IFS=$'\t' read -r name old new
    do
      [[ -f "${formula_dir}/${name}.rb" ]] || die "livecheck named an unknown formula: ${name}"
      if [[ ! "${old}" =~ ${version_re} ]] || [[ ! "${new}" =~ ${version_re} ]] || [[ "${new}" == *..* ]]
      then
        die "refusing unexpected version for ${name}: ${new}"
      fi
      printf '%s\t%s\t%s\n' "${name}" "${old}" "${new}"
    done
}

# Open one pull request for a bump. Runs in its own process, so a failure stops
# only this bump: `pr` restores the base branch and moves on.
open_pull_request()
{
  local name="$1" old="$2" new="$3" base="$4" branch formula formulae="" affected_names existing pr_num head_sha run_count
  local -a paths=()
  branch="bump/${name}-${new}"
  affected_names="$(
    set -e
    affected "${name}"
  )"
  while IFS= read -r formula
  do
    paths+=("Formula/${formula}.rb")
    formulae="${formulae:+${formulae} }${tap}/${formula}"
  done <<<"${affected_names}"
  existing="$(git ls-remote --heads origin "${branch}")"
  if [[ -z "${existing}" ]]
  then
    git switch --create "${branch}" "origin/${base}"
    apply_bump "${name}" "${old}" "${new}" "${base}"
    brew style "${paths[@]}"
    if [[ -f "${lockfile_default}" ]]
    then
      local lock_dirty=""
      lock_dirty="$(git status --porcelain -- "${lockfile_default}")"
      if [[ -n "${lock_dirty}" ]]
      then
        "${script_dir}/check-aitools-lock.sh" --lockfile "${lockfile_default}" --formula-dir "${formula_dir}"
        paths+=("versions/aitools-lock.json")
      fi
    fi
    git add -- "${paths[@]}"
    git commit --message "${name} ${new}"
    git push origin "${branch}"
    git switch "${base}"
  fi
  pr_num="$(gh pr list --base "${base}" --head "${branch}" --state open --json number --jq '.[0].number // empty')"
  if [[ -z "${pr_num}" ]]
  then
    gh pr create --base "${base}" --head "${branch}" --title "${name} ${new}" --body-file - <<EOF
Upstream released ${name} ${new}; the formula had ${old}.

Opened by \`scripts/autobump.sh\`, which dispatched the \`brew test-bot\` workflow
to build, test, and bottle ${formulae}. When it passes, review the diff and
publish with \`gh workflow run publish.yml -f pull_request=<this PR number> -f head_sha=<reviewed commit>\`.
Do not merge this pull request directly: the formula would ship without bottles.

A Ripwire bump fails the installer integration suite on purpose when the
bundled installer or skill set changes: review the payload, then update the
pins in \`tests/helpers/agent_install_helper.bash\`.
EOF
    pr_num="$(gh pr list --base "${base}" --head "${branch}" --state open --json number --jq '.[0].number // empty')"
  fi
  # Pull requests from GITHUB_TOKEN create only an inert action_required pull_request
  # run under first_time_contributors approval; dispatch tests.yml on the branch head.
  head_sha="$(git ls-remote --heads origin "${branch}" | awk '{ print $1 }')"
  run_count="$(
    gh run list --workflow tests.yml --branch "${branch}" --commit "${head_sha}" --json conclusion \
      --jq '[.[] | select(.conclusion != "action_required")] | length'
  )"
  if [[ "${run_count:-0}" -eq 0 ]]
  then
    gh workflow run tests.yml --ref "${branch}" -f "formulae=${formulae}"
  else
    printf '%s: branch %s already has PR #%s and %s tests.yml run(s)\n' "${name}" "${branch}" "${pr_num}" "${run_count}"
  fi
}

main()
{
  local command base="main" name old new dirty="" failures=0
  [[ "$#" -gt 0 ]] || usage
  command="$1"
  shift
  cd "${repo}"
  case "${command}" in
    rewrite)
      [[ "$#" -eq 3 ]] || usage
      bump_text "$1" "$2" "$3"
      ;;
    sync-lock)
      [[ "$#" -eq 3 ]] || usage
      sync_lockfile_for_formula "$1" "$2" "$3"
      ;;
    sync-plugins)
      sync_plugins_cmd "$@"
      ;;
    _apply)
      [[ "$#" -ge 3 && "$#" -le 4 ]] || usage
      apply_bump "$@"
      ;;
    _pr_one)
      open_pull_request "$@"
      ;;
    _revision)
      [[ "$#" -eq 1 ]] || usage
      bump_revision "$1"
      ;;
    check | write | pr)
      if [[ "${command}" == pr ]]
      then
        if [[ "${1:-}" == --base ]]
        then
          [[ "$#" -ge 2 ]] || usage
          base="$2"
          shift 2
        fi
        if [[ "${GITHUB_ACTIONS:-}" != "true" ]]
        then
          dirty="$(git status --porcelain)"
          if [[ -n "${dirty}" ]]
          then
            die "refusing 'pr' with uncommitted changes outside GitHub Actions"
          fi
        fi
      fi
      # Global, not local: the EXIT trap runs after main returns.
      list="$(mktemp)"
      trap 'rm -f "${list:-}"' EXIT
      outdated "$@" >"${list}"
      while IFS=$'\t' read -r name old new
      do
        printf '%s: %s -> %s\n' "${name}" "${old}" "${new}"
        case "${command}" in
          write)
            apply_bump "${name}" "${old}" "${new}"
            ;;
          pr)
            if ! "${BASH:-bash}" "${script_path}" _pr_one "${name}" "${old}" "${new}" "${base}" </dev/null
            then
              printf 'autobump: %s %s failed\n' "${name}" "${new}" >&2
              failures=$((failures + 1))
              git switch --discard-changes "${base}"
            fi
            ;;
          *)
            # check: list the bumps only.
            ;;
        esac
      done <"${list}"
      [[ "${failures}" -eq 0 ]]
      ;;
    *)
      usage
      ;;
  esac
}

main "$@"
