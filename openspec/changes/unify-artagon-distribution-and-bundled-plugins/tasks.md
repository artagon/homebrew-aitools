# Tasks: Unify Artagon Distribution & Bundled 4-Harness Plugins

All phases map 1:1 to the Beads epic DAG in [`research/03-beads-execution-plan.md`](research/03-beads-execution-plan.md). Execute phases strictly in order; never mutate target repositories until Phase 0 sign-off is complete.

## Phase 0 — Governance & Specification Sign-Off (`U1.1`)

- [ ] **0.1** Review and approve this OpenSpec change (`proposal.md`, `design.md`, `tasks.md`, all 5 delta specs, and `research/`).
  - Gate: `openspec validate unify-artagon-distribution-and-bundled-plugins --strict --no-interactive` exits `0`; `brew style` on all added Markdown files exits `0`.
- [ ] **0.2** Promote [`research/02-adr-0003-unified-distribution-and-bundled-plugins.md`](research/02-adr-0003-unified-distribution-and-bundled-plugins.md) to ratified `docs/research/adr-0003-unified-distribution-and-bundled-plugins.md` and resolve the three open questions in `design.md` (Cachix name, `aitools-skills` alias, 60/90-day sunset window).
  - Gate: Operator approval recorded; `ADR-0001` marked superseded by `ADR-0003` while `ADR-0002` remains ratified.

## Phase 1 — Shared CI, Provenance, & Validation Engine (`U1.2` in `artagon/artagon-workflows`)

- [ ] **1.1** Extract parameterized tap scripts (`scripts/ci/*`, `verify-provenance.sh`, `autobump.sh`, `update-tap-docs.sh`, `update-readme-bottles.sh`, `assemble-readme.sh`) and `ast-grep` rules into `artagon/artagon-workflows`.
  - Gate: `brew style`, `shellcheck --severity=info`, `shfmt -ln bats -i 2 -d`, `ast-grep test`, and Bash 3.2 + 5+ Bats suites pass.
- [ ] **1.2** Author reusable, SHA-pinnable GitHub Actions workflows (`tap-tests`, `tap-publish`, `tap-sign-bottles`, `tap-attest`, `tap-autobump`, `plugin-validate`, `nix-check-cache`) with `permissions: {}` and `env:`-only inputs.
  - Gate: `actionlint`, `zizmor --persona=auditor`, and `ast-grep scan` report `0` findings.

## Phase 2 — Semver 4-Harness Marketplace & Bootstrap Plugins (`U2.1`–`U2.3` in `artagon/artagon-plugins`)

- [ ] **2.1** Create public `artagon/artagon-plugins`, wire `plugin-validate` from `artagon/artagon-workflows`, and migrate all `21` clean-room MIT plugins from `artagon/homebrew-aitools` with M2b 4-harness manifests, `apm.yml`, and 3 native marketplaces.
  - Gate: `apm pack --offline --check-clean`, `apm marketplace validate`, `claude plugin validate`, `agy plugin validate --json`, and Bats Bash 3.2 + 5+ pass with zero symlinks or PII.
- [ ] **2.2** Author **`plugins/artagon-nix/`** (`nix-setup` with `policy.allow_implicit_invocation: false`, pure Bash 3.2 read-only `scripts/nix-doctor.sh`, `references/install-nix.md`, `references/install-harnesses.md`, `nix-devshell`, `nix-troubleshoot`, container/Homebrew MDM fallbacks) and **`plugins/artagon-homebrew/`** (`homebrew-setup`, `scripts/homebrew-doctor.sh`, `references/install-homebrew.md`, `references/install-harnesses.md`).
  - Gate: Isolated no-Nix and no-Homebrew Bats fixtures pass under `/bin/bash` 3.2 and Bash 5+ with zero writes to `$HOME` and zero silent `sudo`/`curl | sh` execution; `skill-lint` passes.
- [ ] **2.3** Standardize `*-setup` skills across all plugins with read-only JSON `*-doctor.sh`, `install-homebrew.md`, `install-nix.md`, 5-surface `install-harnesses.md`, and cross-plugin handoff to `artagon-nix`/`artagon-homebrew`; cut immutable semver tag **`v1.0.0`**.
  - Gate: Full `artagon-plugins` CI green; tag `v1.0.0` tarball SHA-256 recorded for Homebrew and Nix pinning.

## Phase 3 — Unified Multi-System Nix Flake (`U3.1`–`U3.3` in `artagon/artagon-nix` & `artagon/formal-nix`)

- [ ] **3.1** Promote `artagon/formal-nix` root `flake.nix`, `lib/`, `pkgs/`, `devshells/`, `checks/`, `templates/`, `restricted/`, and Cachix restricted-exclusion CI into `artagon/artagon-nix`; upgrade legacy `templates/{java,c,cpp,rust}` to native `nix flake init` templates.
  - Gate: `nix flake check` passes across `aarch64-darwin`, `aarch64-linux`, `x86_64-linux`; restricted-exclusion gate verifies `0` `legacyPackages.*.restricted` paths pushed to Cachix.
- [ ] **3.2** Pin `inputs.artagon-plugins` to `v1.0.0` in `artagon/artagon-nix`, implement `lib/mkBundledPlugin.nix` staging `$out/share/artagon/plugins/artagon-<domain>/` passively, export `ARTAGON_PLUGINS_DIR` in `devShells` (zero dotfile writes), and add core AI tool derivations as needed.
  - Gate: `nix flake check` and offline bundle-staging check confirm `$out/share/artagon/plugins/` matches `v1.0.0` with zero symlinks or `$HOME` writes.
- [ ] **3.3** Convert `artagon/formal-nix` into a thin forwarding flake re-exporting `github:artagon/artagon-nix` with deprecation notice.
  - Gate: `nix flake check` confirms `github:artagon/formal-nix` resolves identical packages, `devShells`, `templates`, and `restricted` outputs.

## Phase 4 — Unified Homebrew Tap (`U4.1`–`U4.2` in `artagon/homebrew-artagon`)

- [ ] **4.1** Bootstrap `artagon/homebrew-artagon` wired to `artagon/artagon-workflows`, ref-bound `.github/workflows/sign-bottles.yml@refs/heads/main`, extended `docs/catalog/taxonomy.json` (AI + Formal + Casks), and `scripts/assemble-readme.sh`.
  - Gate: `brew style`, `ast-grep test`/`scan`, and Bats Bash 3.2 + 5+ pass (including negative `verify_provenance.bats` test rejecting cross-tap `aitools` and `formal` bundles).
- [ ] **4.2** Migrate all `15` `homebrew-formal` formulae and `86` `homebrew-aitools` tools (`79` formulae + `7` casks) in staged `publish.yml` batches (3-platform bottles: `arm64_tahoe`, `arm64_linux`, `x86_64_linux`), pinning `resource "artagon-plugins"` at `v1.0.0` for passive `pkgshare/plugins/` staging and adding companion per-package cards (`docs/packages/<name>/{card,cask-card}.md`).
  - Gate: `verify-provenance.sh --offline --require-cosign --all-tags`, `assemble-readme.sh --check`, `update-tap-docs.sh --check`, `update-readme-bottles.sh --check`, and 3-platform E2E matrix pass.

## Phase 5 — Dual-Backend Registrar, Parity, Redirects, & Sunset (`U5.1`–`U6.2`)

- [ ] **5.1** Update `artagon/aitools-skills` to scan both Homebrew (`artagon/artagon` + legacy `artagon/aitools` alias) and Nix (`$ARTAGON_PLUGINS_DIR` / `$NIX_PROFILES/share/artagon/plugins/`) with `--dry-run`, `--offline`, and collision fail-closed checks; publish release + bottle in `artagon/homebrew-artagon`.
  - Gate: `cargo test` and isolated Homebrew + Nix Bats fixtures pass under `/bin/bash` 3.2 and Bash 5+.
- [ ] **5.2** Enable weekly Homebrew-vs-Nix version-parity workflow in `artagon/artagon-workflows` comparing overlapping tools between `artagon/homebrew-artagon` and `artagon/artagon-nix`.
  - Gate: Scheduled workflow dry-run exits `0` with structured drift output.
- [ ] **5.3** Migrate downstream consumers (Titan Protocol Research `apm.yml` + `formal/INSTALL.md`, `artagon-containers`, `artagon-site`, `artagon-wiki`) to `artagon/artagon-plugins#^1.0.0`, `artagon/artagon/<pkg>`, and `github:artagon/artagon-nix`.
  - Gate: Downstream `apm install --frozen`, `apm audit`, and repo check suites pass.
- [ ] **5.4** Commit `tap_migrations.json` in `artagon/homebrew-aitools` and `artagon/homebrew-formal`, pause `autobump.yml`, preserve existing GitHub Releases read-only, and archive `homebrew-aitools`, `homebrew-formal`, and `formal-nix` after the 60–90 day transition window upon explicit operator sign-off.
  - Gate: Local `brew` tap-migration check confirms transparent redirects (including dual formula+cask packages `agency-agents` and `deeptutor`); historic release attestations remain intact.
