#!/usr/bin/env bats
# Bats documentation completeness guard (`artagon-shell/shell-testing/v1`).
#
# Gated in CI by `run_tap_docs_check` (runs on README.md, ABOUT.md, AGENTS.md,
# docs/*, plugins/*, Casks/*, doc scripts, and push to main; skipped on
# Formula/*-only PRs so publish.yml bottle PRs never deadlock).
#
# Executes every contract explicitly under both stock macOS Bash 3.2
# (`BATS_BASH32`) and modern Bash 5+ (`BATS_MODERN_BASH`).

setup_file() {
  export GIT_CONFIG_GLOBAL=/dev/null
  export GIT_CONFIG_NOSYSTEM=1
  export TAP_DOCS_BASH32="${BATS_BASH32:-/bin/bash}"
  export TAP_DOCS_MODERN_BASH="${BATS_MODERN_BASH:-}"
  if [[ -z "${TAP_DOCS_MODERN_BASH}" ]]; then
    local candidate=""
    for candidate in /opt/homebrew/bin/bash /usr/local/bin/bash "$(command -v bash)"; do
      if [[ -x "${candidate}" ]] && "${candidate}" -c '(( BASH_VERSINFO[0] >= 5 ))' 2>/dev/null; then
        TAP_DOCS_MODERN_BASH="${candidate}"
        break
      fi
    done
  fi
  export TAP_DOCS_REPO_ROOT_LIVE="${BATS_REPO_ROOT:-$(cd "${BATS_TEST_DIRNAME}/.." && pwd -P)}"
  export TAP_DOCS_HELPER="${TAP_DOCS_REPO_ROOT_LIVE}/tests/helpers/tap_docs_helper.bash"
  export TAP_DOCS_UPDATE_SCRIPT="${TAP_DOCS_REPO_ROOT_LIVE}/scripts/update-tap-docs.sh"
  export TAP_DOCS_ASSEMBLE_SCRIPT="${TAP_DOCS_REPO_ROOT_LIVE}/scripts/assemble-readme.sh"
  export TAP_DOCS_HAS_BASH32=0

  [[ -f "${TAP_DOCS_HELPER}" ]] || {
    printf 'Missing tap docs helper: %s\n' "${TAP_DOCS_HELPER}" >&2
    return 1
  }
  [[ -x "${TAP_DOCS_UPDATE_SCRIPT}" ]] || {
    printf 'Missing executable update-tap-docs.sh: %s\n' "${TAP_DOCS_UPDATE_SCRIPT}" >&2
    return 1
  }
  [[ -x "${TAP_DOCS_ASSEMBLE_SCRIPT}" ]] || {
    printf 'Missing executable assemble-readme.sh: %s\n' "${TAP_DOCS_ASSEMBLE_SCRIPT}" >&2
    return 1
  }
  [[ -n "${TAP_DOCS_MODERN_BASH}" && -x "${TAP_DOCS_MODERN_BASH}" ]] || {
    printf 'Missing Bash 5+ interpreter: %s\n' "${TAP_DOCS_MODERN_BASH:-unset}" >&2
    return 1
  }

  local mod_ver=""
  mod_ver="$("${TAP_DOCS_MODERN_BASH}" --version | awk 'NR == 1 { print; exit }')"
  [[ "${mod_ver}" =~ version\ [5-9]\. ]] || {
    printf 'BATS_MODERN_BASH must identify Bash 5+ (got: %s)\n' "${mod_ver}" >&2
    return 1
  }

  local b32_ver=""
  if [[ -x "${TAP_DOCS_BASH32}" ]]; then
    b32_ver="$("${TAP_DOCS_BASH32}" --version | awk 'NR == 1 { print; exit }')"
  fi
  if [[ "${b32_ver}" =~ version\ 3\.2\. ]]; then
    TAP_DOCS_HAS_BASH32=1
  elif [[ "$(uname -s)" = "Darwin" ]]; then
    printf 'BATS_BASH32 must identify Bash 3.2 on Darwin (got: %s)\n' "${b32_ver:-missing}" >&2
    return 1
  fi
}

setup() {
  if [[ "${BATS_TEST_DESCRIPTION}" == "bash 3.2:"* ]] && [[ "${TAP_DOCS_HAS_BASH32:-0}" -ne 1 ]]; then
    skip "macOS Bash 3.2 interpreter is not installed on $(uname -s)"
  fi
  export GIT_CONFIG_GLOBAL=/dev/null
  export GIT_CONFIG_NOSYSTEM=1
  export HOME="${BATS_TEST_TMPDIR}/home"
  export TMPDIR="${BATS_TEST_TMPDIR}/tmp"
  mkdir -p "${HOME}" "${TMPDIR}"
}

run_helper_in_shell() {
  local shell_bin="$1"
  local fn_name="$2"
  local target_root="$3"
  # shellcheck disable=SC2016
  "${shell_bin}" -euo pipefail -c '
    source "$1"
    "$2" "$3"
  ' _ "${TAP_DOCS_HELPER}" "${fn_name}" "${target_root}"
}

create_valid_fixture_repo() {
  local repo="$1"
  mkdir -p "${repo}/Formula" "${repo}/Casks" "${repo}/plugins/artagon-demo" "${repo}/docs/packages/demo"

  cat >"${repo}/Formula/demo.rb" <<'EOF'
class Demo < Formula
  desc "Demo formula"
  homepage "https://example.invalid/demo"
  url "https://example.invalid/demo-1.0.0.tar.gz"
  sha256 "aaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa"
  license "MIT"

  def install
    apm_dir = pkgshare/"apm/#{name}"
    apm_dir.mkpath
  end
end
EOF

  cat >"${repo}/Casks/demo-app.rb" <<'EOF'
cask "demo-app" do
  version "1.0.0"
  sha256 "bbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbb"
  url "https://example.invalid/demo-app-#{version}.dmg"
  name "Demo App"
  desc "Demo desktop cask"
  homepage "https://example.invalid/demo-app"
end
EOF

  cat >"${repo}/docs/packages/demo/AGENTS.md" <<'EOF'
# Demo Package Guide
EOF

  cat >"${repo}/docs/packages/README.md" <<'EOF'
# Package Guides

| Package | Guide |
| :--- | :--- |
| `demo` | [`docs/packages/demo/AGENTS.md`](demo/AGENTS.md) |
EOF

  cat >"${repo}/README.md" <<'EOF'
# Demo Tap

## Domain Taxonomy

The tap organizes all **2** tools (**1** formulae + **1** macOS casks) into layers:

| Layer | Domain | Kind & Count | Primary Role |
| :--- | :--- | :--- | :--- |
| **1** | Demo | 1 formula | Demo tools |
| **2** | Casks | 1 cask | Demo casks |

## Formula Catalog by Domain

## Bundled Agent Skills & Plugins

| Formula | Installed Asset Path | Opt-In Activation |
| :--- | :--- | :--- |
| `demo` | `skills/demo/`, `apm/demo/{apm.yml,skills/}`, `plugins/artagon-demo/` | `aitools-skills sync --tap artagon/aitools --formula demo` |

### Repo-Hosted OpenAPM Tool Plugins (`plugins/`)

| Plugin | Paired Tap Formula(e) | Contents | Hooks / Agents |
| :--- | :--- | :--- | :--- |
| [`artagon-demo`](plugins/artagon-demo/README.md) | `artagon/aitools/demo` | Demo skill | Skills only |

## Build Provenance & Verification
EOF

  cat >"${repo}/ABOUT.md" <<'EOF'
# About Demo Tap

## Capability Domains

1. **Demo** (`1` formula) — demo tools
2. **Casks** (`1` cask) — demo casks

## Quick Links

- `plugins/` — 1 plugin (`artagon-{demo}`)
EOF
}

verify_negative_fixtures() {
  local shell_bin="$1"
  local repo="${BATS_TEST_TMPDIR}/fixture-repo"
  create_valid_fixture_repo "${repo}"

  # Baseline fixture passes all checks.
  run_helper_in_shell "${shell_bin}" tap_docs_check_all "${repo}"

  # 1. Missing pkgshare/apm formula row in Bundled Agent Skills & Plugins must fail.
  local repo_missing_row="${BATS_TEST_TMPDIR}/fixture-missing-row"
  cp -R "${repo}" "${repo_missing_row}"
  cat >"${repo_missing_row}/Formula/extra.rb" <<'EOF'
class Extra < Formula
  desc "Extra formula"
  def install
    apm_dir = pkgshare/"apm/#{name}"
    apm_dir.mkpath
  end
end
EOF
  local err="" rc=0
  err="$(run_helper_in_shell "${shell_bin}" tap_docs_check_pkgshare_apm_table "${repo_missing_row}" 2>&1)" || rc=$?
  [[ "${rc}" -ne 0 ]]
  grep -Fq "Formula/extra.rb" <<<"${err}"

  # 2. Row present in Bundled Agent Skills & Plugins but missing `apm/<formula>/` must fail.
  local repo_no_apm_path="${BATS_TEST_TMPDIR}/fixture-no-apm-path"
  cp -R "${repo}" "${repo_no_apm_path}"
  awk '{ gsub(/apm\/demo\//, "skills/only/"); print }' "${repo_no_apm_path}/README.md" >"${repo_no_apm_path}/README.md.tmp"
  mv "${repo_no_apm_path}/README.md.tmp" "${repo_no_apm_path}/README.md"
  rc=0
  err="$(run_helper_in_shell "${shell_bin}" tap_docs_check_pkgshare_apm_table "${repo_no_apm_path}" 2>&1)" || rc=$?
  [[ "${rc}" -ne 0 ]]
  grep -Fq "must reference \`apm/demo/\`" <<<"${err}"

  # 3. Mentioning `| `demo` | ... apm/demo/` only in another README section must NOT satisfy the table check.
  local repo_wrong_section="${BATS_TEST_TMPDIR}/fixture-wrong-section"
  cp -R "${repo}" "${repo_wrong_section}"
  cat >"${repo_wrong_section}/README.md" <<'EOF'
# Demo Tap

## Formula Catalog by Domain

| `demo` | `apm/demo/{apm.yml,skills/}` | wrong section |

## Bundled Agent Skills & Plugins

| Formula | Installed Asset Path | Opt-In Activation |
| :--- | :--- | :--- |

### Repo-Hosted OpenAPM Tool Plugins (`plugins/`)

| Plugin | Paired Tap Formula(e) | Contents | Hooks / Agents |
| :--- | :--- | :--- | :--- |
| [`artagon-demo`](plugins/artagon-demo/README.md) | `artagon/aitools/demo` | Demo skill | Skills only |

## Build Provenance & Verification
EOF
  rc=0
  err="$(run_helper_in_shell "${shell_bin}" tap_docs_check_pkgshare_apm_table "${repo_wrong_section}" 2>&1)" || rc=$?
  [[ "${rc}" -ne 0 ]]
  grep -Fq "Formula/demo.rb" <<<"${err}"

  # 4. Unlisted plugins/artagon-* directory must fail README and ABOUT checks.
  local repo_missing_plugin="${BATS_TEST_TMPDIR}/fixture-missing-plugin"
  cp -R "${repo}" "${repo_missing_plugin}"
  mkdir -p "${repo_missing_plugin}/plugins/artagon-unlisted"
  rc=0
  err="$(run_helper_in_shell "${shell_bin}" tap_docs_check_plugins_table_and_about "${repo_missing_plugin}" 2>&1)" || rc=$?
  [[ "${rc}" -ne 0 ]]
  grep -Fq "plugins/artagon-unlisted is missing a row in README.md" <<<"${err}"
  grep -Fq "plugins/artagon-unlisted is not referenced in ABOUT.md" <<<"${err}"

  # 5. Stale Domain Taxonomy / Capability Domains count must fail.
  local repo_stale_counts="${BATS_TEST_TMPDIR}/fixture-stale-counts"
  cp -R "${repo}" "${repo_stale_counts}"
  cp "${repo_stale_counts}/Formula/demo.rb" "${repo_stale_counts}/Formula/second.rb"
  rc=0
  err="$(run_helper_in_shell "${shell_bin}" tap_docs_check_domain_taxonomy_counts "${repo_stale_counts}" 2>&1)" || rc=$?
  [[ "${rc}" -ne 0 ]]
  grep -Fq "Domain Taxonomy" <<<"${err}"
  grep -Fq "Capability Domains" <<<"${err}"

  # 6. Unlinked docs/packages/<pkg>/AGENTS.md must fail.
  local repo_unlinked_guide="${BATS_TEST_TMPDIR}/fixture-unlinked-guide"
  cp -R "${repo}" "${repo_unlinked_guide}"
  mkdir -p "${repo_unlinked_guide}/docs/packages/orphan"
  printf '# Orphan\n' >"${repo_unlinked_guide}/docs/packages/orphan/AGENTS.md"
  rc=0
  err="$(run_helper_in_shell "${shell_bin}" tap_docs_check_package_guides "${repo_unlinked_guide}" 2>&1)" || rc=$?
  [[ "${rc}" -ne 0 ]]
  grep -Fq "docs/packages/orphan/AGENTS.md" <<<"${err}"
}

create_valid_card_fixture_repo() {
  local repo="$1"
  mkdir -p \
    "${repo}/Formula" \
    "${repo}/Casks" \
    "${repo}/docs/catalog/partials" \
    "${repo}/docs/packages/demo"

  cat >"${repo}/Formula/demo.rb" <<'EOF'
class Demo < Formula
  desc "Demo CLI formula"
  homepage "https://example.invalid/demo"
  url "https://example.invalid/demo-1.0.0.tar.gz"
  sha256 "aaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa"
  license "MIT"

  def install
    apm_dir = pkgshare/"apm/#{name}"
    apm_dir.mkpath
  end
end
EOF

  cat >"${repo}/Casks/demo.rb" <<'EOF'
cask "demo" do
  version "1.0.0"
  sha256 "bbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbb"
  url "https://example.invalid/demo-#{version}.dmg"
  name "Demo Desktop"
  desc "Demo desktop cask sharing name with formula"
  homepage "https://example.invalid/demo-app"
end
EOF

  cat >"${repo}/docs/catalog/partials/core-note.md" <<'EOF'
<details>
<summary><strong>Core domain note</strong></summary>

Core after-table partial marker.

</details>
EOF

  cat >"${repo}/docs/catalog/taxonomy.json" <<'EOF'
{
  "schema": "artagon-tap-taxonomy/v1",
  "flowchart_edges": [
    ["1", "-->", "2"]
  ],
  "domains": [
    {
      "layer": 1,
      "id": "core",
      "title": "Core Tools",
      "anchor": "1-core-tools",
      "short_label": "1. Core",
      "kind": "formula",
      "role": "Core demo formulae",
      "about_summary": "core demo formulae",
      "quick_start_comment": "1. Core tools:",
      "before_table_include": "",
      "after_table_include": "docs/catalog/partials/core-note.md"
    },
    {
      "layer": 2,
      "id": "casks",
      "title": "macOS Casks",
      "anchor": "2-macos-casks",
      "short_label": "2. Casks",
      "kind": "cask",
      "role": "Demo desktop apps",
      "about_summary": "demo desktop apps",
      "quick_start_comment": "2. Desktop casks:",
      "before_table_include": "",
      "after_table_include": ""
    }
  ]
}
EOF

  cat >"${repo}/docs/packages/demo/AGENTS.md" <<'EOF'
# Demo Guide
EOF

  cat >"${repo}/docs/packages/demo/card.md" <<'EOF'
---
name: demo
kind: formula
domain: core
sub_domain: Demo Core
order: 10
upstream_label: example/demo
upstream_url: https://example.invalid/demo
license: MIT
binaries: "`demo`, `pkgshare/apm/demo`"
guide: docs/packages/demo/AGENTS.md
mcp_transport: stdio
mcp_entrypoint: "\"$PREFIX/opt/demo/bin/demo\" mcp"
mcp_notes: "Demo stdio MCP"
mcp_order: 10
pkgshare_assets: "`apm/demo/{apm.yml,skills/}`"
pkgshare_activation: "`aitools-skills sync --tap artagon/aitools --formula demo`"
pkgshare_order: 10
quick_start: true
---

# `demo`

Hardened demo CLI; see [agent guide](AGENTS.md).
EOF

  cat >"${repo}/docs/packages/demo/cask-card.md" <<'EOF'
---
name: demo
kind: cask
domain: casks
sub_domain: Desktop App
order: 10
upstream_label: example/demo-app
upstream_url: https://example.invalid/demo-app
license: MIT
binaries: "`Demo.app`"
guide: docs/packages/demo/AGENTS.md
quick_start: true
---

# `demo` (macOS Cask)

Signed demo desktop app; see [agent guide](AGENTS.md).
EOF

  cat >"${repo}/README.md" <<'EOF'
# Demo Tap

## Quick Start

<!-- BEGIN TAP_QUICK_START_BUNDLES -->
stale
<!-- END TAP_QUICK_START_BUNDLES -->

## Domain Taxonomy

<!-- BEGIN TAP_DOMAIN_TAXONOMY -->
stale
<!-- END TAP_DOMAIN_TAXONOMY -->

## Formula Catalog by Domain

<!-- BEGIN TAP_DOMAIN_CATALOG -->
stale
<!-- END TAP_DOMAIN_CATALOG -->

## MCP Server Reference

<!-- BEGIN TAP_MCP_REFERENCE -->
stale
<!-- END TAP_MCP_REFERENCE -->

## Bundled Agent Skills & Plugins

<!-- BEGIN TAP_PKGSHARE_SKILLS -->
stale
<!-- END TAP_PKGSHARE_SKILLS -->

### Repo-Hosted OpenAPM Tool Plugins (`plugins/`)

## Build Provenance & Verification
EOF

  cat >"${repo}/ABOUT.md" <<'EOF'
# About Demo Tap

## Capability Domains

<!-- BEGIN ABOUT_CAPABILITY_DOMAINS -->
stale
<!-- END ABOUT_CAPABILITY_DOMAINS -->

## Quick Links
EOF

  cat >"${repo}/docs/packages/README.md" <<'EOF'
# Package Cards & Guides

<!-- BEGIN PACKAGE_CARDS_AND_GUIDES -->
stale
<!-- END PACKAGE_CARDS_AND_GUIDES -->
EOF
}

verify_assemble_readme_fixtures() {
  local shell_bin="$1"
  local repo="${BATS_TEST_TMPDIR}/card-fixture-repo"
  create_valid_card_fixture_repo "${repo}"

  # Stale --check fails before assembly.
  local err="" rc=0
  err="$(TAP_CARDS_REPO_ROOT="${repo}" "${shell_bin}" "${TAP_DOCS_ASSEMBLE_SCRIPT}" --check 2>&1)" || rc=$?
  [[ "${rc}" -ne 0 ]]
  grep -Fq "out of date" <<<"${err}"

  # Assembly succeeds and subsequent --check exits 0.
  TAP_CARDS_REPO_ROOT="${repo}" "${shell_bin}" "${TAP_DOCS_ASSEMBLE_SCRIPT}"
  TAP_CARDS_REPO_ROOT="${repo}" "${shell_bin}" "${TAP_DOCS_ASSEMBLE_SCRIPT}" --check

  # Verify Mermaid labels, dual formula+cask links, guide rewriting, and after-table partial order.
  grep -Fq 'D1["1. Core (1)"] --> D2["2. Casks (1)"]' "${repo}/README.md"
  # shellcheck disable=SC2016
  grep -Fq '[`demo`](Formula/demo.rb) · [card](docs/packages/demo/card.md)' "${repo}/README.md"
  # shellcheck disable=SC2016
  grep -Fq '[`demo`](Casks/demo.rb) · [card](docs/packages/demo/cask-card.md)' "${repo}/README.md"
  grep -Fq '(docs/packages/demo/AGENTS.md)' "${repo}/README.md"
  # shellcheck disable=SC2016
  grep -Fq '| `demo` | Formula | 1 (Core) | Demo Core | [`card.md`](demo/card.md) | [`docs/packages/demo/AGENTS.md`](demo/AGENTS.md) |' "${repo}/docs/packages/README.md"
  # shellcheck disable=SC2016
  grep -Fq '| `demo` | Cask | 2 (Casks) | Desktop App | [`cask-card.md`](demo/cask-card.md) | [`docs/packages/demo/AGENTS.md`](demo/AGENTS.md) |' "${repo}/docs/packages/README.md"

  local row_line=0 partial_line=0
  row_line="$(awk '/Formula\/demo\.rb/ { print NR; exit }' "${repo}/README.md")"
  partial_line="$(awk '/Core after-table partial marker\./ { print NR; exit }' "${repo}/README.md")"
  [[ "${row_line}" -gt 0 && "${partial_line}" -gt "${row_line}" ]]

  # Assembled fixture satisfies existing taxonomy count and package-guide helpers.
  run_helper_in_shell "${shell_bin}" tap_docs_check_domain_taxonomy_counts "${repo}"
  run_helper_in_shell "${shell_bin}" tap_docs_check_package_guides "${repo}"

  # Negative 1: Missing formula card must fail.
  local repo_no_fcard="${BATS_TEST_TMPDIR}/card-fixture-no-fcard"
  cp -R "${repo}" "${repo_no_fcard}"
  rm -f "${repo_no_fcard}/docs/packages/demo/card.md"
  rc=0
  err="$(TAP_CARDS_REPO_ROOT="${repo_no_fcard}" "${shell_bin}" "${TAP_DOCS_ASSEMBLE_SCRIPT}" --check 2>&1)" || rc=$?
  [[ "${rc}" -ne 0 ]]
  grep -Fq "missing package card docs/packages/demo/card.md" <<<"${err}"

  # Negative 2: Missing cask card must fail.
  local repo_no_ccard="${BATS_TEST_TMPDIR}/card-fixture-no-ccard"
  cp -R "${repo}" "${repo_no_ccard}"
  rm -f "${repo_no_ccard}/docs/packages/demo/cask-card.md"
  rc=0
  err="$(TAP_CARDS_REPO_ROOT="${repo_no_ccard}" "${shell_bin}" "${TAP_DOCS_ASSEMBLE_SCRIPT}" --check 2>&1)" || rc=$?
  [[ "${rc}" -ne 0 ]]
  grep -Fq "missing package card docs/packages/demo/cask-card.md" <<<"${err}"

  # Negative 3: Orphan formula card must fail.
  local repo_orphan_f="${BATS_TEST_TMPDIR}/card-fixture-orphan-f"
  cp -R "${repo}" "${repo_orphan_f}"
  mkdir -p "${repo_orphan_f}/docs/packages/ghost"
  cp "${repo_orphan_f}/docs/packages/demo/card.md" "${repo_orphan_f}/docs/packages/ghost/card.md"
  rc=0
  err="$(TAP_CARDS_REPO_ROOT="${repo_orphan_f}" "${shell_bin}" "${TAP_DOCS_ASSEMBLE_SCRIPT}" --check 2>&1)" || rc=$?
  [[ "${rc}" -ne 0 ]]
  grep -Fq "Orphan formula card docs/packages/ghost/card.md" <<<"${err}"

  # Negative 4: Orphan cask card must fail.
  local repo_orphan_c="${BATS_TEST_TMPDIR}/card-fixture-orphan-c"
  cp -R "${repo}" "${repo_orphan_c}"
  mkdir -p "${repo_orphan_c}/docs/packages/ghost-app"
  cp "${repo_orphan_c}/docs/packages/demo/cask-card.md" "${repo_orphan_c}/docs/packages/ghost-app/cask-card.md"
  rc=0
  err="$(TAP_CARDS_REPO_ROOT="${repo_orphan_c}" "${shell_bin}" "${TAP_DOCS_ASSEMBLE_SCRIPT}" --check 2>&1)" || rc=$?
  [[ "${rc}" -ne 0 ]]
  grep -Fq "Orphan cask card docs/packages/ghost-app/cask-card.md" <<<"${err}"

  # Negative 5: Unknown domain must fail.
  local repo_bad_dom="${BATS_TEST_TMPDIR}/card-fixture-bad-dom"
  cp -R "${repo}" "${repo_bad_dom}"
  awk '{ sub(/^domain: core$/, "domain: nonexistent"); print }' \
    "${repo_bad_dom}/docs/packages/demo/card.md" >"${repo_bad_dom}/docs/packages/demo/card.md.tmp"
  mv "${repo_bad_dom}/docs/packages/demo/card.md.tmp" "${repo_bad_dom}/docs/packages/demo/card.md"
  rc=0
  err="$(TAP_CARDS_REPO_ROOT="${repo_bad_dom}" "${shell_bin}" "${TAP_DOCS_ASSEMBLE_SCRIPT}" --check 2>&1)" || rc=$?
  [[ "${rc}" -ne 0 ]]
  grep -Fq "unknown domain nonexistent" <<<"${err}"

  # Negative 6: Kind/domain mismatch (formula assigned to cask domain) must fail.
  local repo_kind_mismatch="${BATS_TEST_TMPDIR}/card-fixture-kind-mismatch"
  cp -R "${repo}" "${repo_kind_mismatch}"
  awk '{ sub(/^domain: core$/, "domain: casks"); print }' \
    "${repo_kind_mismatch}/docs/packages/demo/card.md" >"${repo_kind_mismatch}/docs/packages/demo/card.md.tmp"
  mv "${repo_kind_mismatch}/docs/packages/demo/card.md.tmp" "${repo_kind_mismatch}/docs/packages/demo/card.md"
  rc=0
  err="$(TAP_CARDS_REPO_ROOT="${repo_kind_mismatch}" "${shell_bin}" "${TAP_DOCS_ASSEMBLE_SCRIPT}" --check 2>&1)" || rc=$?
  [[ "${rc}" -ne 0 ]]
  grep -Fq "does not match domain casks kind cask" <<<"${err}"

  # Negative 7: Unlinked AGENTS.md guide must fail.
  local repo_unlinked_agent="${BATS_TEST_TMPDIR}/card-fixture-unlinked-agent"
  cp -R "${repo}" "${repo_unlinked_agent}"
  mkdir -p "${repo_unlinked_agent}/docs/packages/extra"
  printf '# Unlinked\n' >"${repo_unlinked_agent}/docs/packages/extra/AGENTS.md"
  rc=0
  err="$(TAP_CARDS_REPO_ROOT="${repo_unlinked_agent}" "${shell_bin}" "${TAP_DOCS_ASSEMBLE_SCRIPT}" --check 2>&1)" || rc=$?
  [[ "${rc}" -ne 0 ]]
  grep -Fq "docs/packages/extra/AGENTS.md is not linked from any card" <<<"${err}"

  # Negative 8: Formula declaring pkgshare/"apm/ without apm/<name>/ in card pkgshare_assets must fail.
  local repo_missing_apm="${BATS_TEST_TMPDIR}/card-fixture-missing-apm"
  cp -R "${repo}" "${repo_missing_apm}"
  awk '{ sub(/apm\/demo\//, "skills/only/"); print }' \
    "${repo_missing_apm}/docs/packages/demo/card.md" >"${repo_missing_apm}/docs/packages/demo/card.md.tmp"
  mv "${repo_missing_apm}/docs/packages/demo/card.md.tmp" "${repo_missing_apm}/docs/packages/demo/card.md"
  rc=0
  err="$(TAP_CARDS_REPO_ROOT="${repo_missing_apm}" "${shell_bin}" "${TAP_DOCS_ASSEMBLE_SCRIPT}" --check 2>&1)" || rc=$?
  [[ "${rc}" -ne 0 ]]
  grep -Fq "must reference apm/demo/" <<<"${err}"

  # Negative 9: Symlink inside docs/packages/ must fail.
  local repo_symlink="${BATS_TEST_TMPDIR}/card-fixture-symlink"
  cp -R "${repo}" "${repo_symlink}"
  ln -s "${repo_symlink}/README.md" "${repo_symlink}/docs/packages/demo/evil.md"
  rc=0
  err="$(TAP_CARDS_REPO_ROOT="${repo_symlink}" "${shell_bin}" "${TAP_DOCS_ASSEMBLE_SCRIPT}" --check 2>&1)" || rc=$?
  [[ "${rc}" -ne 0 ]]
  grep -Fq "Symlink not allowed" <<<"${err}"
}

@test "bash 3.2: live README.md and ABOUT.md pass update-tap-docs.sh --check" {
  TAP_DOCS_REPO_ROOT="${TAP_DOCS_REPO_ROOT_LIVE}" "${TAP_DOCS_BASH32}" "${TAP_DOCS_UPDATE_SCRIPT}" --check
}

@test "bash 3.2: live README.md, ABOUT.md, and docs/packages/README.md pass assemble-readme.sh --check" {
  TAP_CARDS_REPO_ROOT="${TAP_DOCS_REPO_ROOT_LIVE}" "${TAP_DOCS_BASH32}" "${TAP_DOCS_ASSEMBLE_SCRIPT}" --check
}

@test "bash 3.2: live README.md pkgshare/apm table covers every Formula/*.rb declaring pkgshare/apm" {
  run_helper_in_shell "${TAP_DOCS_BASH32}" tap_docs_check_pkgshare_apm_table "${TAP_DOCS_REPO_ROOT_LIVE}"
}

@test "bash 3.2: live README.md plugins table and ABOUT.md cover every plugins/artagon-* directory" {
  run_helper_in_shell "${TAP_DOCS_BASH32}" tap_docs_check_plugins_table_and_about "${TAP_DOCS_REPO_ROOT_LIVE}"
}

@test "bash 3.2: live README.md Domain Taxonomy, ABOUT.md Capability Domains, and docs/packages/README.md stay synchronized" {
  run_helper_in_shell "${TAP_DOCS_BASH32}" tap_docs_check_domain_taxonomy_counts "${TAP_DOCS_REPO_ROOT_LIVE}"
  run_helper_in_shell "${TAP_DOCS_BASH32}" tap_docs_check_package_guides "${TAP_DOCS_REPO_ROOT_LIVE}"
}

@test "bash 3.2: negative fixtures reject missing pkgshare/apm rows, plugins, counts, and package guides" {
  verify_negative_fixtures "${TAP_DOCS_BASH32}"
}

@test "bash 3.2: assemble-readme.sh validates dual formula+cask cards, Mermaid labels, partial placement, and negative rejections" {
  verify_assemble_readme_fixtures "${TAP_DOCS_BASH32}"
}

@test "bash 5+: live README.md and ABOUT.md pass update-tap-docs.sh --check" {
  TAP_DOCS_REPO_ROOT="${TAP_DOCS_REPO_ROOT_LIVE}" "${TAP_DOCS_MODERN_BASH}" "${TAP_DOCS_UPDATE_SCRIPT}" --check
}

@test "bash 5+: live README.md, ABOUT.md, and docs/packages/README.md pass assemble-readme.sh --check" {
  TAP_CARDS_REPO_ROOT="${TAP_DOCS_REPO_ROOT_LIVE}" "${TAP_DOCS_MODERN_BASH}" "${TAP_DOCS_ASSEMBLE_SCRIPT}" --check
}

@test "bash 5+: live README.md pkgshare/apm table covers every Formula/*.rb declaring pkgshare/apm" {
  run_helper_in_shell "${TAP_DOCS_MODERN_BASH}" tap_docs_check_pkgshare_apm_table "${TAP_DOCS_REPO_ROOT_LIVE}"
}

@test "bash 5+: live README.md plugins table and ABOUT.md cover every plugins/artagon-* directory" {
  run_helper_in_shell "${TAP_DOCS_MODERN_BASH}" tap_docs_check_plugins_table_and_about "${TAP_DOCS_REPO_ROOT_LIVE}"
}

@test "bash 5+: live README.md Domain Taxonomy, ABOUT.md Capability Domains, and docs/packages/README.md stay synchronized" {
  run_helper_in_shell "${TAP_DOCS_MODERN_BASH}" tap_docs_check_domain_taxonomy_counts "${TAP_DOCS_REPO_ROOT_LIVE}"
  run_helper_in_shell "${TAP_DOCS_MODERN_BASH}" tap_docs_check_package_guides "${TAP_DOCS_REPO_ROOT_LIVE}"
}

@test "bash 5+: negative fixtures reject missing pkgshare/apm rows, plugins, counts, and package guides" {
  verify_negative_fixtures "${TAP_DOCS_MODERN_BASH}"
}

@test "bash 5+: assemble-readme.sh validates dual formula+cask cards, Mermaid labels, partial placement, and negative rejections" {
  verify_assemble_readme_fixtures "${TAP_DOCS_MODERN_BASH}"
}
