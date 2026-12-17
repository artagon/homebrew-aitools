# Phased Beads Execution Plan: Unified Distribution & Bundled Plugins (`U1`–`U6`)

This plan decomposes ADR-0003 into six dependency-ordered Beads epics (`U1`–`U6`) with disjoint repository ownership, explicit verification gates, and zero-downtime cutover checkpoints. Do **not** initialize or mutate target repos until ADR-0003 and this OpenSpec change are approved.

## Epic DAG

```mermaid
flowchart LR
  U1["U1: Governance & Shared CI (artagon-workflows)"] --> U2["U2: Semver 4-Harness Marketplace (artagon-plugins)"]
  U1 --> U3["U3: Unified Nix Flake (artagon-nix)"]
  U1 --> U4["U4: Unified Homebrew Tap (homebrew-artagon)"]
  U2 --> U3
  U2 --> U4
  U3 --> U5["U5: Dual-Backend Registrar, Parity & Consumers"]
  U4 --> U5
  U5 --> U6["U6: Deprecation Redirects & Legacy Archival"]
```

## Epic & Task Breakdown

| Epic | Task ID | Repo | Scope | Depends On | Mandatory Verification Gate |
| :--- | :--- | :--- | :--- | :--- | :--- |
| **`U1`** | `U1.1` | `homebrew-aitools` | Ratify ADR-0003 (`docs/research/adr-0003-unified-distribution-and-bundled-plugins.md`) and approve this OpenSpec change | — | `openspec validate unify-artagon-distribution-and-bundled-plugins --strict`, `brew style` |
| **`U1`** | `U1.2` | `artagon-workflows` | Extract parameterized tap scripts (`scripts/ci/*`, `verify-provenance.sh`, `autobump.sh`, `update-tap-docs.sh`, `update-readme-bottles.sh`, `assemble-readme.sh`), `ast-grep` rules, and SHA-pinned reusable workflows (`tap-tests`, `tap-publish`, `tap-sign-bottles`, `tap-attest`, `tap-autobump`, `plugin-validate`, `nix-check-cache`) | `U1.1` | `actionlint`, `zizmor --persona=auditor`, `ast-grep test`, Bash 3.2 + 5+ Bats suites |
| **`U2`** | `U2.1` | `artagon-plugins` | Initialize public `artagon/artagon-plugins` with M2b 4-harness manifests, `apm.yml`, 3 native marketplaces, CI via `artagon-workflows`, and migrate all 21 existing plugins from `homebrew-aitools` (updating `homepage`/`repository` + zero-symlink/zero-PII guards) | `U1.2` | `apm pack --offline --check-clean`, `apm marketplace validate`, `claude`/`agy` validate, Bats Bash 3.2 + 5+ |
| **`U2`** | `U2.2` | `artagon-plugins` | Author **`plugins/artagon-nix/`** (`nix-setup`, read-only JSON `scripts/nix-doctor.sh`, `references/install-nix.md`, `references/install-harnesses.md`, `nix-devshell`, `nix-troubleshoot`, container/Homebrew MDM fallback) and **`plugins/artagon-homebrew/`** (`homebrew-setup`, `scripts/homebrew-doctor.sh`, `references/install-homebrew.md`, `references/install-harnesses.md`) | `U2.1` | Isolated no-Nix and no-Homebrew fixture tests under Bash 3.2 + 5+, `skill-lint`, `apm pack --offline --check-clean` |
| **`U2`** | `U2.3` | `artagon-plugins` | Standardize `*-setup` skills across all migrated plugins to include `*-doctor.sh` + `install-homebrew.md` + `install-nix.md` + 5-surface `install-harnesses.md` + cross-plugin handoff to `artagon-nix`/`artagon-homebrew`; cut signed semver tag **`v1.0.0`** | `U2.2` | Full `artagon-plugins` CI green, `skill-lint`, `v1.0.0` immutable tag + SHA-256 recorded |
| **`U3`** | `U3.1` | `artagon-nix` | Promote `artagon/formal-nix` root `flake.nix`, `lib/`, `pkgs/`, `devshells/`, `checks/`, `templates/`, `restricted/`, and Cachix restricted-exclusion CI into `artagon/artagon-nix`; convert legacy `templates/{java,c,cpp,rust}` to native `nix flake init` templates | `U1.2` | `nix flake check` across `aarch64-darwin`, `aarch64-linux`, `x86_64-linux`; restricted-exclusion gate asserts 0 restricted paths in Cachix |
| **`U3`** | `U3.2` | `artagon-nix` | Add `inputs.artagon-plugins` pinned to `v1.0.0`, implement `lib/mkBundledPlugin.nix` staging `$out/share/artagon/plugins/artagon-<domain>/` passively, wire `ARTAGON_PLUGINS_DIR` into `devShells` (zero dotfile writes), and add Nix packages for core AI tools where practical | `U2.3`, `U3.1` | `nix flake check`, offline bundle-staging check verifies `$out/share/artagon/plugins/` matches `v1.0.0` without symlinks or dotfile mutation |
| **`U3`** | `U3.3` | `formal-nix` | Replace `artagon/formal-nix` implementation with thin forwarding `flake.nix` re-exporting `github:artagon/artagon-nix` + 60–90 day deprecation notice | `U3.2` | `nix flake check` confirms `github:artagon/formal-nix` resolves identical packages, devShells, templates, and restricted outputs |
| **`U4`** | `U4.1` | `homebrew-artagon` | Bootstrap `artagon/homebrew-artagon` consuming `artagon-workflows` reusable workflows, `sign-bottles.yml@refs/heads/main` OIDC signing bound strictly to `artagon/homebrew-artagon`, extended 11-domain `docs/catalog/taxonomy.json`, and `scripts/assemble-readme.sh` | `U1.2`, `U2.3` | `brew style`, `ast-grep`, Bats Bash 3.2 + 5+ (`verify_provenance.bats` rejects cross-tap `aitools`/`formal` bundles!) |
| **`U4`** | `U4.2` | `homebrew-artagon` | Migrate `homebrew-formal` (15 formulae) + `homebrew-aitools` (79 formulae + 7 casks) in staged batches via `publish.yml` (`macos-26` + `ubuntu-24.04` + `ubuntu-24.04-arm`), pinning `resource "artagon-plugins"` at `v1.0.0` for passive `pkgshare/plugins/` staging + companion package cards (`docs/packages/<name>/{card,cask-card}.md`) | `U4.1` | 3-platform signed bottles + `verify-provenance.sh --offline --require-cosign --all-tags`, `assemble-readme.sh --check`, `update-tap-docs.sh --check`, 3-platform E2E matrix |
| **`U5`** | `U5.1` | `aitools-skills` | Extend registrar CLI to discover plugins from both `artagon/artagon` Homebrew `pkgshare/plugins/` (with `artagon/aitools` backward-compatible alias) and Nix `$ARTAGON_PLUGINS_DIR` / `$NIX_PROFILES/share/artagon/plugins/`; publish new release + bottle in `homebrew-artagon` | `U3.2`, `U4.2` | `cargo test`, isolated Homebrew + Nix fixture Bats tests (`--dry-run`, `--offline`, collision fail-closed) |
| **`U5`** | `U5.2` | `artagon-workflows` | Enable weekly Homebrew-vs-Nix upstream version-parity workflow comparing `homebrew-artagon` and `artagon-nix` overlapping tools (`dafny`, `z3@4.16`, `apalache`, `tlaplus`, `tree-sitter-*`, `lean-lsp-mcp`, `lean-probe`) | `U3.2`, `U4.2` | Parity workflow dry-run passes with structured drift report |
| **`U5`** | `U5.3` | Downstream repos | Migrate downstream `apm.yml` and docs (Titan, `artagon-containers`, `artagon-site`, `artagon-wiki`) to `artagon/artagon-plugins#^1.0.0`, `artagon/artagon/<pkg>`, and `github:artagon/artagon-nix` | `U4.2`, `U5.1` | Downstream CI + `apm install --frozen` + `apm audit` green |
| **`U6`** | `U6.1` | `homebrew-aitools`, `homebrew-formal` | Commit `tap_migrations.json` mapping all migrated formulae/casks to `artagon/artagon`, update README deprecation banners (60–90 day window), pause `autobump.yml`, preserve existing GitHub Releases read-only | `U4.2` | Local `brew` tap-migration resolution check verifies transparent redirect; zero deleted releases |
| **`U6`** | `U6.2` | `homebrew-aitools`, `homebrew-formal`, `formal-nix` | After 60–90 day transition window with zero blocking regressions, archive `homebrew-aitools`, `homebrew-formal`, and `formal-nix` read-only on GitHub | `U5.3`, `U6.1` | Operator sign-off; archived repos retain read-only releases and provenance attestations |
