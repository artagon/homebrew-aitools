# Proposal: Unify Artagon Homebrew, Nix, & Semver 4-Harness Plugin Distribution

## Why

Artagon's developer CLIs, formal verification toolchains, Nix flakes, and coding-agent plugins are currently split across six active repositories (`artagon/homebrew-aitools`, `artagon/homebrew-formal`, `artagon/formal-nix`, `artagon/artagon-nix`, `artagon/artagon-workflows`, and `artagon/aitools-skills`), creating three structural problems documented in [`research/01-current-repo-inventory-and-duplication.md`](research/01-current-repo-inventory-and-duplication.md) and [`research/02-adr-0003-unified-distribution-and-bundled-plugins.md`](research/02-adr-0003-unified-distribution-and-bundled-plugins.md):

1. **Fragmented package-and-plugin bundling:** Formal compilers live in `homebrew-formal`, Nix formal packages live in `formal-nix`, and formal harness plugins live in `homebrew-aitools`. Installing a Homebrew or Nix package does not bundle its matching 4-harness plugin offline, and downstream `apm.yml` manifests must pin raw 40-character commit SHAs because Homebrew bottle release tags (`<formula>-<version>`) prevent clean repo-wide plugin semver tags (`v1.0.0`).
2. **Duplicated tap automation (~3,500+ LOC):** `homebrew-aitools` and `homebrew-formal` copy nearly identical `scripts/ci/*`, `verify-provenance.sh`, `autobump.sh`, `update-tap-docs.sh`, `update-readme-bottles.sh`, `rules/*`, and five GitHub Actions workflows, forcing manual porting of every fix and feature (including PR #252's card-driven `assemble-readme.sh` catalog).
3. **Missing zero-prerequisite bootstrap:** Users starting with no Nix (or no Homebrew) have no neutral plugin (`artagon-nix` / `artagon-homebrew`) that diagnoses their host and guides opt-in installation, configuration, and fallback selection before running tool setup skills.

## What Changes

Adopt the 4-repository Variant 1 architecture proposed in **ADR-0003** ([`research/02-adr-0003-unified-distribution-and-bundled-plugins.md`](research/02-adr-0003-unified-distribution-and-bundled-plugins.md)) and sequenced in [`research/03-beads-execution-plan.md`](research/03-beads-execution-plan.md):

- **Canonical Semver 4-Harness Marketplace (`artagon/artagon-plugins`):** Extract all `21` existing clean-room MIT plugins from `homebrew-aitools` into a dedicated semver-tagged (`vMAJOR.MINOR.PATCH`) marketplace serving Claude Code, OpenAI Codex, GitHub Copilot CLI, Google Antigravity (`agy`), and OpenAPM (`apm`). Standardize every plugin's `*-setup` skill (`allow_implicit_invocation: false`) with a read-only JSON `*-doctor.sh`, `install-homebrew.md`, `install-nix.md`, and 5-surface `install-harnesses.md`.
- **Zero-Prerequisite Bootstrap Plugins (`artagon-nix` & `artagon-homebrew`):** Add `plugins/artagon-nix/` (`nix-setup`, `nix-doctor.sh`, `nix-devshell`, `nix-troubleshoot`, container/Homebrew MDM fallbacks) and `plugins/artagon-homebrew/` (`homebrew-setup`, `homebrew-doctor.sh`) so users with neither Nix nor Homebrew can bootstrap either backend safely with explicit consent.
- **Unified Homebrew Tap (`artagon/homebrew-artagon`):** Consolidate `homebrew-aitools` (`86` tools) and `homebrew-formal` (`15` formulae) into one tap (`101` tools) backed by the card-driven `docs/catalog/taxonomy.json` + `scripts/assemble-readme.sh` catalog, changed-formula sharding (`plan-ci.sh`), SLSA v1 + Sigstore `cosign` v3 OIDC signing bound to `artagon/homebrew-artagon`, passive Pattern 3 `pkgshare/plugins/` bundling of pinned `artagon-plugins@vX.Y.Z` tags, and zero-downtime `tap_migrations.json` redirects on both legacy taps.
- **Unified Multi-System Nix Flake (`artagon/artagon-nix`):** Promote `formal-nix`'s auto-discovering root `flake.nix` (`pkgs/`, `devshells/`, `checks/`, `templates/`, `restricted/`, Cachix restricted-exclusion gate) into `artagon/artagon-nix`, upgrade legacy `templates/{java,c,cpp,rust}` to native `nix flake init` templates, passively stage pinned `artagon-plugins@vX.Y.Z` into `$out/share/artagon/plugins/` and `ARTAGON_PLUGINS_DIR`, preserve all `ADR-0002` restricted-license guardrails, and replace `formal-nix` with a forwarding flake prior to archival.
- **Shared CI Engine & Dual-Backend Registrar (`artagon/artagon-workflows` & `artagon/aitools-skills`):** Centralize parameterized tap/plugin/Nix workflows in `artagon/artagon-workflows` (SHA-pinned), extend `aitools-skills` to discover and register bundled plugins from both Homebrew `pkgshare` and Nix `$ARTAGON_PLUGINS_DIR` / `$NIX_PROFILES/share/artagon/plugins/`, and add weekly Homebrew-vs-Nix version parity checks.

## Capabilities

### New Capabilities

- `semver-four-harness-marketplace`: Dedicated `artagon/artagon-plugins` semver-tagged (`vMAJOR.MINOR.PATCH`) 4-harness + OpenAPM plugin marketplace with standardized explicit-only `*-setup` skills, read-only JSON `*-doctor.sh` diagnostics, dual Homebrew/Nix install references, 5-surface harness config guides, and clean-room MIT enforcement.
- `bootstrap-plugins-nix-and-homebrew`: Zero-prerequisite `plugins/artagon-nix/` and `plugins/artagon-homebrew/` bootstrap plugins enabling host diagnosis, explicit opt-in Nix/Homebrew installation (never silent `sudo` or `curl | sh`), cross-plugin backend handoff, and corporate/MDM container or Homebrew fallbacks.
- `unified-homebrew-artagon-tap`: Consolidated `artagon/homebrew-artagon` Homebrew tap uniting AI tools, macOS casks, and formal verification formulae with `tap_migrations.json` redirects on legacy taps, passive Pattern 3 `pkgshare/plugins/` bundling of pinned `artagon-plugins@vX.Y.Z` tarballs, card-driven catalog assembly, changed-formula CI sharding, and ref-bound SLSA v1 + Sigstore `cosign` v3 provenance.
- `unified-artagon-nix-flake`: Consolidated `artagon/artagon-nix` multi-system Nix flake absorbing `formal-nix` and legacy templates, passively staging pinned `artagon-plugins@vX.Y.Z` into `$out/share/artagon/plugins/` and `devShells`, enforcing `ADR-0002` restricted-license isolation and Cachix exclusion, and deprecating `formal-nix` via a forwarding flake.
- `dual-backend-plugin-registrar-and-ci`: Generalized `aitools-skills` registrar supporting both Homebrew and Nix bundled plugin discovery with `--dry-run` / `--offline` fail-closed safety, SHA-pinned shared CI/provenance workflows in `artagon/artagon-workflows`, and weekly Homebrew-vs-Nix version parity checks.

### Modified Capabilities

<!-- None: openspec/specs/ currently contains no baseline capability specifications. -->

## Out of Scope

- Consolidating or modifying one-off Java early-access taps (`artagon/homebrew-jdkvalhalla`, `artagon/homebrew-jdk26ea`, `artagon/homebrew-jextract`).
- Mutating live user dotfiles (`~/.claude*`, `~/.codex*`, `~/.gemini*`, `~/.config/*`, `~/.hammerspoon`, `~/.homebrew/trust.json`, `~/.sigstore`) or invoking `sudo` / `curl | sh` silently during package installs, `nix develop`, or automated tests.
- Relaxing `ADR-0002` restricted-license boundaries (Meta `code-proof`, `leanified-hoare-logic`, and `proofcert` MUST remain exclusively under `artagon/artagon-nix` `legacyPackages.<system>.restricted` and excluded from default checks and public binary caches).
- Direct-merging Homebrew formula PRs outside `publish.yml` (`brew pr-pull` + `.github/workflows/sign-bottles.yml@refs/heads/main`).
- Executing cross-repo migrations or creating/archiving GitHub repositories before this OpenSpec proposal and ADR-0003 are approved.

## Impact

- **Target repositories (upon approval and execution):** `artagon/artagon-plugins` (new), `artagon/homebrew-artagon` (new), `artagon/artagon-nix` (unified root flake), `artagon/artagon-workflows` (shared CI/provenance engine), `artagon/aitools-skills` (dual-backend discovery), and legacy sunset repositories `artagon/homebrew-aitools`, `artagon/homebrew-formal`, and `artagon/formal-nix` (redirect/forwarding window then read-only archival).
- **Downstream consumers:** Projects using `apm.yml` (such as Titan Protocol Research) switch from raw commit SHAs on `artagon/homebrew-aitools` to semver ranges on `artagon/artagon-plugins` (`#^1.0.0`), while Homebrew users migrate transparently via `tap_migrations.json` and Nix users via the `formal-nix` forwarding flake.
- **Evidence backing this proposal:** [`research/README.md`](research/README.md), [`research/01-current-repo-inventory-and-duplication.md`](research/01-current-repo-inventory-and-duplication.md), [`research/02-adr-0003-unified-distribution-and-bundled-plugins.md`](research/02-adr-0003-unified-distribution-and-bundled-plugins.md), and [`research/03-beads-execution-plan.md`](research/03-beads-execution-plan.md).
