# Integration and provenance tests (`bats-core`)

Repository structural checks use `ast-grep test --config sgconfig.yml` and
`ast-grep scan --config sgconfig.yml --inspect summary`. See
[ast-grep checks](../docs/ast-grep.md) for rule coverage, fixtures, and parser limits.

Run the `bats-core` 1.14+ suites (`artagon-shell/shell-testing/v1`) from the repository root:

```sh
rtk bats --tap tests/integration_agent_install.bats
rtk bats --tap tests/verify_provenance.bats
rtk bats --tap tests/update_tap_docs.bats
rtk bats --tap tests/tap_docs.bats
rtk bats --tap tests/ci_workflow_plan.bats
rtk bats --tap tests/cask_postflight_defaults.bats
BATS_REQUIRE_APM=1 rtk bats --tap tests/plugin_apm_packaging.bats
```

Override target interpreters or the Ripwire payload root with environment variables:

```sh
BATS_BASH32=/bin/bash \
BATS_MODERN_BASH=/opt/homebrew/bin/bash \
BATS_RIPWIRE_PKGSHARE=/opt/homebrew/opt/ripwire/share/ripwire \
  rtk bats --tap tests/*.bats
```

The plugin suite uses Ruby to check direct README links and the
[skill cases](skill-cases.md) for the editing, search, language server,
Projections and Vale bundles. Each skill needs a prompt, a distinct near
miss and an expected outcome. Use those cases in a disposable workspace
to evaluate how an agent selects and uses each skill. The static check
does not run an agent. With `BATS_REQUIRE_APM=1`, the suite requires OpenAPM
for offline packaging and isolated install, audit and removal tests.

## 1. Agent installer integration suite (`tests/integration_agent_install.bats` + `tests/helpers/agent_install_helper.bash`)

Requires `bats-core`, Ruby, `jq`, a modern Bash 5+ (`BATS_MODERN_BASH`), the matching installed `ripwire` payload (`BATS_RIPWIRE_PKGSHARE`), and stock macOS `/bin/bash` 3.2 (`BATS_BASH32`) on Darwin. On macOS, missing prerequisites fail `setup_file` and zero cases skip; on Linux (where `/bin/bash` is Bash 5.x), the `(bash 3.2)` cells report explicit TAP skips while all `(bash 5+)` cells run natively against GNU userland.

Both entrypoints run across every scenario under both target shells: the standalone `scripts/install-agent-skills.sh` script and the exact `Formula/ripwire.rb` wrapper heredoc evaluated by Ruby, preserving Ruby interpolation and shell escaping. `setup_file` verifies the bundled installer's SHA-256 against the pinned digest in `tests/helpers/agent_install_helper.bash` and copies the real payload into `$BATS_FILE_TMPDIR`, so upstream hook `chmod` calls cannot touch installed Homebrew files.

Each `@test` gets an isolated `$BATS_TEST_TMPDIR` containing its own temporary `HOME`, `TMPDIR`, and allowlisted `PATH` plus the selected Bash interpreter. No installed agent executable or live agent configuration participates. Explicit hook cases register real Claude/Codex hooks in temporary JSON files and verify idempotence without executing hooks.

## 2. Provenance verifier suite (`tests/verify_provenance.bats` + `tests/helpers/provenance_helper.bash`)

Requires `bats-core`, `jq`, `curl`, `git`, `shasum` or `sha256sum`, a modern Bash 5+ (`BATS_MODERN_BASH`), and stock macOS `/bin/bash` 3.2 (`BATS_BASH32`) on Darwin (explicitly skipped on Linux where `/bin/bash` is 5.x). Every `@test` runs in an isolated `$BATS_TEST_TMPDIR` `HOME`, `TMPDIR`, and allowlisted `PATH` with deterministic `gh`, `cosign`, and `brew` shims, so no network calls, `~/.sigstore` caches, or `~/.homebrew/trust.json` writes occur.

Coverage across both target shells (`/bin/bash` 3.2 and Bash 5+) includes:

- deterministic metadata parsing across all bottled `Formula/*.rb` files (`on_macos`/`on_arm` blocks, `resource "license"` stanzas, `v`-less tags, `cellar: :any`, and hyphenated formula names), plus full `file:///` fixture verification across every bottled formula;
- multi-platform (`arm64_tahoe`, `arm64_linux`, `x86_64_linux`) column-aligned `bottle do` blocks, `--all-tags` / `--bottle-tag all` / `--bottle-tag x86_64_linux` verification, multi-tag `README.md` rendering, and `ci::bottle_tag_sort_rank` ordering;
- `revision`, `rebuild`, `@` (`%40`), `+` (`%2B`), and explicit `version` stanzas;
- fail-closed rejection of stale `bottle do` blocks after `autobump.sh` version bumps;
- `--save-bundles` export followed by air-gapped `--offline --bundle-dir ... --trusted-root ...` verification (without `curl` on `PATH`, without passing deprecated `--offline` to `cosign` v3, and without mutating `--bundle-dir`);
- corrupted bottle digests, `.sha256` sidecar mismatches, missing `--` Homebrew subjects, two-bundle split-subject substitution attacks, wrong X.509 SANs, and detached `.spdx.json` tampering against both `bottle-lineage/v1` and `cosign` DSSE predicates;
- `cosign` optional skip vs `--require-cosign`, isolated `--homebrew` (`USER` fallback, `XDG_CONFIG_HOME`, `HOMEBREW_USER_CONFIG_HOME`, `GH_CONFIG_DIR` preservation, tap drift, and empty `brew verify` results), `scripts/update-readme-bottles.sh` (`--check` / atomic write), `scripts/ci/common.sh` caller-state preservation, `scripts/ci/publish-bottles.sh` block-aware `bottle do ... end` + `README.md` marker validation, and `set -u` early-exit `TMPDIR` cleanup.

## 3. Cask `postflight_steps` defaults suite (`tests/cask_postflight_defaults.bats`)

Requires `bats-core`, Ruby, a modern Bash 5+ (`BATS_MODERN_BASH`), and stock macOS `/bin/bash` 3.2 (`BATS_BASH32`) on Darwin (skipped on Linux where `/bin/bash` is 5.x). Extracts the inline `postflight_steps` scripts from the `markdown-preview`, `ghostty`, `hammerspoon`, and `headroom-zantos` casks. Tests run each script in `$BATS_TEST_TMPDIR` with stubbed `defaults` and `duti` binaries. They verify default hardening, precedence for `HOMEBREW_<CASK>_*` over `HOMEBREW_AITOOLS_*`, `CI` gating, and `duti` idempotency.

## 4. Tap docs inventory, completeness, & CI planner suites (`tests/update_tap_docs.bats`, `tests/tap_docs.bats`, `tests/ci_workflow_plan.bats`)

Require `bats-core`, `jq`, `git`, a modern Bash 5+ (`BATS_MODERN_BASH`), and stock macOS `/bin/bash` 3.2 (`BATS_BASH32`) on Darwin (skipped on Linux). `tests/update_tap_docs.bats` verifies `scripts/update-tap-docs.sh`, `scripts/ci/verify-patch-policy.sh`, and `scripts/ci/publish-bottles.sh` (`README.md` + `ABOUT.md` marker sync, multi-platform bottle sorting, license normalization, cask counts, and tamper rejection outside fenced blocks). `tests/tap_docs.bats` (`tests/helpers/tap_docs_helper.bash`, gated by `run_tap_docs_check` so `Formula/*.rb`-only PRs stay unblocked) verifies `scripts/update-tap-docs.sh --check`, `scripts/assemble-readme.sh --check` (per-package `docs/packages/<name>/{card,cask-card}.md` parity, 9-domain `docs/catalog/taxonomy.json` validation, dual formula+cask handling, symlink rejection, and deterministic assembly of `README.md`, `ABOUT.md`, and `docs/packages/README.md`), and documentation completeness across `README.md` (`## Bundled Agent Skills & Plugins` `pkgshare/apm/<formula>/` rows, `### Repo-Hosted OpenAPM Tool Plugins` rows, and Domain Taxonomy counts), `ABOUT.md` plugin coverage, and `docs/packages/README.md` links. `tests/ci_workflow_plan.bats` verifies `scripts/ci/plan-ci.sh` and `scripts/ci/merge-provenance-shards.sh`.
