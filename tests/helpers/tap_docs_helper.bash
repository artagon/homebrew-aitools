# Bats helper for tests/tap_docs.bats.
#
# Target contract (artagon-shell/shell-testing/v1):
# - Language: Bash 3.2+ sourced Bats helper.
# - Role: Validates hand-maintained tap documentation completeness across
#   README.md (`## Bundled Agent Skills & Plugins`, `### Repo-Hosted OpenAPM Tool Plugins`,
#   `## Domain Taxonomy`), ABOUT.md (`## Capability Domains`, plugin catalog), and
#   docs/packages/README.md against live Formula/*.rb, Casks/*.rb, and plugins/artagon-*.
# - State: Read-only against the target repo root; zero live dotfile or network access.
# - Platform: macOS BSD and Linux GNU userland; requires awk, basename, grep, sort.
# shellcheck shell=bash disable=SC2310,SC2312

tap_docs_extract_section() {
  local file="$1"
  local start_heading="$2"
  local stop_heading_re="$3"
  awk -v start="${start_heading}" -v stop_re="${stop_heading_re}" '
    $0 == start {
      in_section = 1
      found = 1
      next
    }
    in_section && $0 ~ stop_re {
      exit 0
    }
    in_section {
      print
    }
    END {
      if (!found) {
        exit 2
      }
    }
  ' "${file}"
}

tap_docs_check_pkgshare_apm_table() {
  local repo_root="$1"
  local readme="${repo_root}/README.md"
  local formula_dir="${repo_root}/Formula"

  if [[ ! -f "${readme}" ]]; then
    printf 'tap-docs: missing README.md at %s\n' "${readme}" >&2
    return 1
  fi
  if [[ ! -d "${formula_dir}" ]]; then
    printf 'tap-docs: missing Formula/ directory at %s\n' "${formula_dir}" >&2
    return 1
  fi

  local section=""
  if ! section="$(tap_docs_extract_section "${readme}" "## Bundled Agent Skills & Plugins" "^(## |### Repo-Hosted OpenAPM Tool Plugins)")"; then
    printf 'tap-docs: missing "## Bundled Agent Skills & Plugins" section in %s\n' "${readme}" >&2
    return 1
  fi

  local -a formula_files=()
  shopt -s nullglob
  formula_files=("${formula_dir}"/*.rb)
  shopt -u nullglob

  local failures=0 checked=0 rb="" name="" row=""
  for rb in ${formula_files[@]+"${formula_files[@]}"}; do
    [[ -f "${rb}" ]] || continue
    if ! grep -Fq 'pkgshare/"apm/' "${rb}"; then
      continue
    fi
    name="$(basename "${rb}" .rb)"
    checked=$((checked + 1))

    row="$(
      awk -v name="${name}" '
        index($0, "| `" name "` |") == 1 {
          print
          exit
        }
      ' <<<"${section}"
    )"
    if [[ -z "${row}" ]]; then
      printf 'tap-docs: Formula/%s.rb declares pkgshare/"apm/ but is missing a row in README.md "## Bundled Agent Skills & Plugins"\n' "${name}" >&2
      failures=$((failures + 1))
      continue
    fi

    if ! grep -Fq "apm/${name}/" <<<"${row}"; then
      # shellcheck disable=SC2016
      printf 'tap-docs: README.md "## Bundled Agent Skills & Plugins" row for `%s` must reference `apm/%s/`\n' "${name}" "${name}" >&2
      failures=$((failures + 1))
    fi
  done

  if [[ "${checked}" -eq 0 ]]; then
    printf 'tap-docs: expected at least one Formula/*.rb declaring pkgshare/"apm/ under %s\n' "${formula_dir}" >&2
    return 1
  fi

  [[ "${failures}" -eq 0 ]]
}

tap_docs_about_mentions_plugin() {
  local about="$1"
  local plugin="$2"
  if grep -Fq "${plugin}" "${about}"; then
    return 0
  fi

  local slug="${plugin#artagon-}"
  if [[ "${slug}" = "${plugin}" ]]; then
    return 1
  fi

  awk -v slug="${slug}" '
    {
      line = $0
      while (match(line, /artagon-\{[A-Za-z0-9_,-]+\}/)) {
        token = substr(line, RSTART + 9, RLENGTH - 10)
        n = split(token, parts, ",")
        for (i = 1; i <= n; i++) {
          if (parts[i] == slug) {
            found = 1
            exit 0
          }
        }
        line = substr(line, RSTART + RLENGTH)
      }
    }
    END {
      exit(found ? 0 : 1)
    }
  ' "${about}"
}

tap_docs_check_plugins_table_and_about() {
  local repo_root="$1"
  local readme="${repo_root}/README.md"
  local about="${repo_root}/ABOUT.md"
  local plugins_dir="${repo_root}/plugins"

  if [[ ! -f "${readme}" ]]; then
    printf 'tap-docs: missing README.md at %s\n' "${readme}" >&2
    return 1
  fi
  if [[ ! -f "${about}" ]]; then
    printf 'tap-docs: missing ABOUT.md at %s\n' "${about}" >&2
    return 1
  fi
  if [[ ! -d "${plugins_dir}" ]]; then
    printf 'tap-docs: missing plugins/ directory at %s\n' "${plugins_dir}" >&2
    return 1
  fi

  local section=""
  if ! section="$(tap_docs_extract_section "${readme}" "### Repo-Hosted OpenAPM Tool Plugins (\`plugins/\`)" "^## ")"; then
    # shellcheck disable=SC2016
    printf 'tap-docs: missing "### Repo-Hosted OpenAPM Tool Plugins (`plugins/`)" section in %s\n' "${readme}" >&2
    return 1
  fi

  local -a plugin_dirs=()
  shopt -s nullglob
  plugin_dirs=("${plugins_dir}"/artagon-*)
  shopt -u nullglob

  local failures=0 checked=0 pdir="" plugin="" row=""
  for pdir in ${plugin_dirs[@]+"${plugin_dirs[@]}"}; do
    [[ -d "${pdir}" ]] || continue
    plugin="$(basename "${pdir}")"
    checked=$((checked + 1))

    row="$(
      awk -v plugin="${plugin}" '
        /^\|/ && index($0, "`" plugin "`") > 0 {
          print
          exit
        }
      ' <<<"${section}"
    )"
    if [[ -z "${row}" ]]; then
      printf 'tap-docs: plugins/%s is missing a row in README.md "### Repo-Hosted OpenAPM Tool Plugins"\n' "${plugin}" >&2
      failures=$((failures + 1))
    fi

    if ! tap_docs_about_mentions_plugin "${about}" "${plugin}"; then
      printf 'tap-docs: plugins/%s is not referenced in ABOUT.md\n' "${plugin}" >&2
      failures=$((failures + 1))
    fi
  done

  if [[ "${checked}" -eq 0 ]]; then
    printf 'tap-docs: expected at least one plugins/artagon-* directory under %s\n' "${plugins_dir}" >&2
    return 1
  fi

  [[ "${failures}" -eq 0 ]]
}

tap_docs_check_domain_taxonomy_counts() {
  local repo_root="$1"
  local readme="${repo_root}/README.md"
  local about="${repo_root}/ABOUT.md"

  local -a formula_files=() cask_files=()
  shopt -s nullglob
  formula_files=("${repo_root}"/Formula/*.rb)
  cask_files=("${repo_root}"/Casks/*.rb)
  shopt -u nullglob

  local formula_count="${#formula_files[@]}"
  local cask_count="${#cask_files[@]}"
  local total_count=$((formula_count + cask_count))

  local taxonomy=""
  if ! taxonomy="$(tap_docs_extract_section "${readme}" "## Domain Taxonomy" "^## ")"; then
    printf 'tap-docs: missing "## Domain Taxonomy" section in %s\n' "${readme}" >&2
    return 1
  fi

  local failures=0
  local expected_summary="**${total_count}** tools (**${formula_count}** formulae + **${cask_count}** macOS casks)"
  if ! grep -Fq "${expected_summary}" <<<"${taxonomy}"; then
    printf 'tap-docs: README.md "## Domain Taxonomy" summary does not match expected "%s"\n' "${expected_summary}" >&2
    failures=$((failures + 1))
  fi

  local sums="" readme_formula_sum=0 readme_cask_sum=0
  sums="$(
    awk '
      /^\| \*\*[0-9]+\*\* \|/ {
        if (match($0, /\| [0-9]+ formula(e)? \|/)) {
          val = substr($0, RSTART + 2, RLENGTH - 4)
          sub(/ formula(e)?$/, "", val)
          fsum += val + 0
        }
        if (match($0, /\| [0-9]+ cask(s)? \|/)) {
          val = substr($0, RSTART + 2, RLENGTH - 4)
          sub(/ cask(s)?$/, "", val)
          csum += val + 0
        }
      }
      END {
        printf "%d %d\n", fsum + 0, csum + 0
      }
    ' <<<"${taxonomy}"
  )"
  read -r readme_formula_sum readme_cask_sum <<<"${sums}"
  if [[ "${readme_formula_sum}" -ne "${formula_count}" ]]; then
    printf 'tap-docs: README.md Domain Taxonomy formula counts sum to %d (expected %d)\n' "${readme_formula_sum}" "${formula_count}" >&2
    failures=$((failures + 1))
  fi
  if [[ "${readme_cask_sum}" -ne "${cask_count}" ]]; then
    printf 'tap-docs: README.md Domain Taxonomy cask counts sum to %d (expected %d)\n' "${readme_cask_sum}" "${cask_count}" >&2
    failures=$((failures + 1))
  fi

  local about_domains=""
  if ! about_domains="$(tap_docs_extract_section "${about}" "## Capability Domains" "^## ")"; then
    printf 'tap-docs: missing "## Capability Domains" section in %s\n' "${about}" >&2
    return 1
  fi

  local about_formula_sum=0 about_cask_sum=0
  sums="$(
    awk '
      /^[0-9]+\. \*\*/ {
        if (match($0, /\(`[0-9]+` formula(e)?\)/)) {
          val = substr($0, RSTART + 2, RLENGTH - 3)
          sub(/` formula(e)?$/, "", val)
          fsum += val + 0
        }
        if (match($0, /\(`[0-9]+` cask(s)?\)/)) {
          val = substr($0, RSTART + 2, RLENGTH - 3)
          sub(/` cask(s)?$/, "", val)
          csum += val + 0
        }
      }
      END {
        printf "%d %d\n", fsum + 0, csum + 0
      }
    ' <<<"${about_domains}"
  )"
  read -r about_formula_sum about_cask_sum <<<"${sums}"
  if [[ "${about_formula_sum}" -ne "${formula_count}" ]]; then
    printf 'tap-docs: ABOUT.md Capability Domains formula counts sum to %d (expected %d)\n' "${about_formula_sum}" "${formula_count}" >&2
    failures=$((failures + 1))
  fi
  if [[ "${about_cask_sum}" -ne "${cask_count}" ]]; then
    printf 'tap-docs: ABOUT.md Capability Domains cask counts sum to %d (expected %d)\n' "${about_cask_sum}" "${cask_count}" >&2
    failures=$((failures + 1))
  fi

  [[ "${failures}" -eq 0 ]]
}

tap_docs_check_package_guides() {
  local repo_root="$1"
  local pkg_dir="${repo_root}/docs/packages"
  local pkg_readme="${pkg_dir}/README.md"

  if [[ ! -f "${pkg_readme}" ]]; then
    printf 'tap-docs: missing %s\n' "${pkg_readme}" >&2
    return 1
  fi

  local -a guides=()
  shopt -s nullglob
  guides=("${pkg_dir}"/*/AGENTS.md)
  shopt -u nullglob

  local failures=0 guide="" pkg=""
  for guide in ${guides[@]+"${guides[@]}"}; do
    [[ -f "${guide}" ]] || continue
    pkg="$(basename "$(dirname "${guide}")")"
    if ! grep -Fq "(${pkg}/AGENTS.md)" "${pkg_readme}"; then
      printf 'tap-docs: docs/packages/%s/AGENTS.md is not linked from docs/packages/README.md\n' "${pkg}" >&2
      failures=$((failures + 1))
    fi
  done

  [[ "${failures}" -eq 0 ]]
}

tap_docs_check_all() {
  local repo_root="$1"
  local rc=0
  tap_docs_check_pkgshare_apm_table "${repo_root}" || rc=1
  tap_docs_check_plugins_table_and_about "${repo_root}" || rc=1
  tap_docs_check_domain_taxonomy_counts "${repo_root}" || rc=1
  tap_docs_check_package_guides "${repo_root}" || rc=1
  return "${rc}"
}
