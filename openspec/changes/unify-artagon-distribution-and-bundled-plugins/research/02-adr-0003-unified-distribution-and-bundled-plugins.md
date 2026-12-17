# ADR-0003: Unified Artagon Distribution Topology & Bundled 4-Harness Plugins

- **Status:** Proposed (`2026-12-17`)
- **Supersedes:** [`docs/research/adr-0001-formal-toolchain-topology.md`](../../../../docs/research/adr-0001-formal-toolchain-topology.md) (supersedes the two-tap Homebrew split and standalone `formal-nix` split)
- **Preserves:** [`docs/research/adr-0002-restricted-licenses.md`](../../../../docs/research/adr-0002-restricted-licenses.md) (all restricted-license, Cachix, mirroring, and interim-pin guardrails remain strictly binding)
- **Owner:** Artagon Tap, Flake, & Plugin Maintainers

## Context

Artagon distributes developer CLIs, local MCP servers, formal verification toolchains, and 4-harness coding-agent plugins across six active repositories (`homebrew-aitools`, `homebrew-formal`, `formal-nix`, `artagon-nix`, `artagon-workflows`, `aitools-skills`). The goal is a unified user experience where **every harness plugin bundles setup instructions to install and configure its matching Homebrew or Nix package on the user's machine, and every Homebrew or Nix package passively bundles its matching plugin offline** — including bootstrapping users who start with neither Nix nor Homebrew installed.

Keeping plugins inside a Homebrew tap causes three structural problems:

1. **Semver tag collision:** Homebrew taps publish hundreds of `<formula>-<version>` bottle release tags, preventing clean repo-wide plugin semantic version tags (`v1.0.0`, `v1.1.0`) for `apm.yml` range pins (`#^1.0.0`).
2. **Self-referential Pattern 3 pins:** Formulae bundling `plugins/` from the same tap cannot pin their own commit SHA in `resource "artagon-plugins"` and must lag behind `HEAD`.
3. **Asymmetric Nix & harness fetches:** `artagon-nix` and zero-tool users bootstrapping Nix via a plugin should not have to clone a Homebrew tap containing 100+ formulae, docs, and Bats suites just to obtain plugin Markdown and Bash doctor scripts.

Conversely, collapsing Homebrew and Nix into one single polyglot Git repository fails because daily `autobump.yml` Homebrew bottle commits churn the repository tree hash constantly, invalidating Nix `flake.lock` source tarballs and forcing unnecessary `/nix/store` copies.

## Decision

Adopt the **4-Repository Variant 1 Architecture** (leaving one-off Java taps `homebrew-jdkvalhalla`, `homebrew-jdk26ea`, and `homebrew-jextract` untouched):

1. **`artagon/artagon-plugins` (Canonical Semver 4-Harness + OpenAPM Marketplace):**
   - Hosts all clean-room MIT plugins (`plugins/artagon-*`) with M2b 4-harness manifests (`.claude-plugin`, `.codex-plugin`, `.antigravity-plugin`, `.github/plugin`) plus root `apm.yml` and the three native marketplace JSON catalogs.
   - Publishes independent semantic version tags (`vMAJOR.MINOR.PATCH`) verified by `apm pack --offline --check-clean`, `claude plugin validate`, `agy plugin validate --json`, `ast-grep`, Bash 3.2 lint, and `artagon-skills-eval`.
   - Adds two zero-prerequisite bootstrap plugins:
     - **`plugins/artagon-nix/`** (`nix-setup` + `scripts/nix-doctor.sh` + `references/install-nix.md` + `references/install-harnesses.md` + `nix-devshell` + `nix-troubleshoot`) for users who have no Nix installed or need container/Homebrew fallbacks under corporate/MDM restrictions.
     - **`plugins/artagon-homebrew/`** (`homebrew-setup` + `scripts/homebrew-doctor.sh` + `references/install-homebrew.md` + `references/install-harnesses.md`) for users who have no Homebrew installed.
   - Standardizes every tool/domain plugin's `*-setup` skill (`allow_implicit_invocation: false`) to ship a read-only JSON `*-doctor.sh`, `references/install-homebrew.md`, `references/install-nix.md`, and 5-surface `references/install-harnesses.md`, with cross-plugin handoff to `artagon-nix` or `artagon-homebrew` whenever a chosen backend is absent.

2. **`artagon/homebrew-artagon` (Unified Homebrew Tap):**
   - Consolidates `artagon/homebrew-aitools` (`86` tools: `79` formulae + `7` casks) and `artagon/homebrew-formal` (`15` formulae) into one tap (`101` tools total) organized by an extended `docs/catalog/taxonomy.json` + per-package cards (`docs/packages/<name>/{card,cask-card}.md`) assembled by `scripts/assemble-readme.sh`.
   - Formulae paired with a plugin pin an immutable `artagon/artagon-plugins` semver release tag (`resource "artagon-plugins"` with literal `url` + `sha256`) and passively stage `pkgshare/plugins/artagon-<domain>/` and `pkgshare/apm/<formula>/` with zero live dotfile mutation; `caveats` prints opt-in registration and doctor commands.
   - Retains `scripts/ci/plan-ci.sh` changed-formula sharding so AI-tool PRs never trigger heavy `.NET 10`/JDK/formal builds, and signs all bottles under `.github/workflows/sign-bottles.yml@refs/heads/main` bound strictly to `artagon/homebrew-artagon`.
   - Both legacy taps (`artagon/homebrew-aitools` and `artagon/homebrew-formal`) receive `tap_migrations.json` redirecting every migrated formula/cask to `artagon/artagon`, retain existing GitHub Releases read-only for historic provenance verification, and are archived after a 60–90 day deprecation window.

3. **`artagon/artagon-nix` (Unified Multi-System Nix Flake):**
   - Promotes `artagon/formal-nix`'s root `flake.nix` and directory auto-discovery architecture (`lib/`, `pkgs/`, `devshells/`, `checks/`, `templates/`, `restricted/`) into `artagon/artagon-nix`.
   - Converts legacy `artagon-nix/templates/{java,c,cpp,rust}` from git-submodule symlinks into native `nix flake init -t github:artagon/artagon-nix#<template>` flake templates alongside formal templates.
   - Pins `inputs.artagon-plugins = { url = "github:artagon/artagon-plugins/vX.Y.Z"; flake = false; }` in `flake.lock` and provides `lib/mkBundledPlugin.nix` so Nix packages passively stage `$out/share/artagon/plugins/artagon-<domain>/` and `devShells` export `ARTAGON_PLUGINS_DIR` without mutating user dotfiles.
   - Preserves all `ADR-0002` guardrails: `allowUnfree = false` by default, restricted Meta packages strictly under `legacyPackages.<system>.restricted`, excluded from default `nix flake check` and Cachix pushes.
   - Converts `artagon/formal-nix` into a thin forwarding flake re-exporting `github:artagon/artagon-nix` for 60–90 days before archival.

4. **`artagon/artagon-workflows` (Shared CI, Provenance, & Validation Engine):**
   - Hosts reusable, SHA-pinned workflows and parameterized helper scripts for Homebrew tap CI/provenance/docs, OpenAPM 4-harness plugin validation, Nix multi-system checks + Cachix restricted-exclusion gates, and weekly Homebrew-vs-Nix upstream version parity reports.

5. **Dual-Backend Skill Registrar (`artagon/aitools-skills`):**
   - Extends discovery beyond `artagon/aitools` to scan both `artagon/artagon` Homebrew `pkgshare/plugins/` and Nix `$ARTAGON_PLUGINS_DIR` / `$NIX_PROFILES/share/artagon/plugins/`, preserving backward-compatible `artagon/aitools` alias recognition and fail-closed `--offline` / `--dry-run` safety.

## Alternatives Rejected

- **Variant 2 (keep `plugins/` inside `artagon/homebrew-artagon`):** Rejected because Homebrew bottle release tags collide with plugin semver tags, Pattern 3 formulae suffer self-referential commit-pin lag, and Nix-only users without Homebrew must clone a large tap repo to reach `artagon-nix`.
- **Single polyglot monorepo (Homebrew + Nix + Plugins in one repo):** Rejected because daily `autobump.yml` Homebrew bottle commits continuously invalidate Nix flake source hashes and couple unrelated CI pipelines.
- **Keep `homebrew-aitools` + `homebrew-formal` + `formal-nix` + `artagon-nix` split:** Rejected because script/workflow duplication (~3,500+ LOC) and fragmented UX (`2` taps + `2` Nix repos + unbundled formal plugins) create ongoing maintenance drift.

## Consequences & Reversal Conditions

- **Positive:** One plugin marketplace (`artagon/artagon-plugins`) with clean semver pins; symmetric offline plugin bundling in both Homebrew and Nix; zero-prerequisite onboarding via `artagon-nix` and `artagon-homebrew`; one Homebrew tap (`artagon/homebrew-artagon`); one Nix flake (`artagon/artagon-nix`); zero duplicated tap scripts.
- **Migration cost:** One-time `tap_migrations.json` rollout on `homebrew-aitools` and `homebrew-formal`, one-time bottle re-signing under `artagon/homebrew-artagon`, and one-time marketplace URL update for existing `homebrew-aitools` plugin subscribers (mitigated by a 60–90 day transition notice).
- **Reversal condition:** If `artagon/homebrew-artagon` `push`-to-`main` `brew audit` or release-tag count ever degrades GitHub API/CI performance past acceptable SLOs, formal formulae can be split back into a child tap using the exact same `tap_migrations.json` mechanism while keeping `artagon/artagon-plugins`, `artagon/artagon-nix`, and `artagon/artagon-workflows` unchanged.
