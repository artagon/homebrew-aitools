# ADR-0001: Formal Verification Toolchain Topology (Homebrew Taps, Nix Flake, & OpenAPM Plugins)

- **Status:** Ratified (`2026-12-16`)
- **Bead:** `E1.1`
- **Owner:** Artagon Tap & Flake Maintainers
- **Related:** [`plan-taps-flakes-skills.md`](plan-taps-flakes-skills.md), [`beads-epics-proposal.md`](beads-epics-proposal.md), [`adr-0002-restricted-licenses.md`](adr-0002-restricted-licenses.md)

## Context

Formal verification toolchains (Dafny on `.NET 10`, Lean 4 + Lake via `elan`, classic JVM TLA+, Apalache, TLAPS, and native non-JVM TLA+ checkers `manyan`, `tla-rs`, `tlaplus-tlx`) face widespread upstream deprecations and gaps in `homebrew/core` and `NixOS/nixpkgs` as of December 2026:

- `homebrew/core/dafny` was deprecated on `2026-11-10` (EOL `.NET 8`).
- `homebrew/cask/tla+-toolbox` was disabled on `2026-12-08` (Gatekeeper).
- `homebrew/core/lean` was removed on `2025-06-29` in favor of `elan-init`.
- `tlaplus`, `tlaps`, `apalache`, `manyan`, `tla-rs`, `lean-lsp-mcp`, and `lean-probe` are absent from `homebrew/core`.

Placing heavy `.NET 10`, JDK, Poly/ML, and Z3 builds directly into `artagon/homebrew-aitools` would inflate CI build times and bottle sizes for AI-agent CLI users, while splitting OpenAPM agent plugins across multiple marketplaces would fragment `apm marketplace add` UX.

## Decision

Adopt **Option C (Hybrid Split) with the Toolchain-Owning Placement Rule** and a dedicated standalone multi-system Nix flake:

1. **`artagon/homebrew-formal` (new public Homebrew tap):**
   - Owns all formal compilers, checkers, provers, solvers, and TLA+ MCP servers whose toolchains live in this tap: `manyan` (pipeline canary), `tla-rs` (`tla` + `tla-mcp`), `tlaplus-tlx` (`bin/tlx`), `tlauc`, `tlaplus` (CalVer source build + `CommunityModules`), `apalache`, `tlaps`, `tlapm-mcp` (`v0.0.2`), keg-only frozen `z3@4.16` (`4.16.0`), and `dafny` (`.NET 10`).
   - Runs its own isolated CI, SLSA v1 + Sigstore `cosign` v3 OIDC bottle signing (`sign-bottles.yml@refs/heads/main` bound exclusively to `artagon/homebrew-formal`), provenance verification, `autobump.sh`, `ast-grep`, and Bats suites.
2. **`artagon/homebrew-aitools` (existing public Homebrew tap & unified OpenAPM marketplace):**
   - Owns Lean MCP servers (`Formula/lean-lsp-mcp.rb`, `Formula/lean-probe.rb` — whose toolchain manager `elan-init` resides in `homebrew/core`; no Pattern-3 `resource "artagon-plugins"` in v1).
   - Owns all 4 clean-room MIT OpenAPM 4-harness plugins (`plugins/artagon-dafny/`, `plugins/artagon-lean/`, `plugins/artagon-tlaplus/`, `plugins/artagon-code-proof/`) registered atomically across `apm.yml` and the 3 repo-level marketplaces (`.claude-plugin`, `.agents/plugins`, `.github/plugin`).
   - Zero cross-tap build-time `depends_on`; plugins discover installed binaries on `PATH` through passive read-only JSON `*-doctor.sh` scripts.
3. **`artagon/formal-nix` (new public multi-system Nix flake):**
   - Standalone flake targeting `aarch64-darwin`, `aarch64-linux`, and `x86_64-linux`, cross-linked from `artagon/artagon-nix`.
   - Declares upfront flake inputs (`nixpkgs`, optional `lean4-nix`) and uses directory auto-discovery (`pkgs/`, `devshells/`, `checks/`, `templates/`, `restricted/`) so parallel tasks do not collide on `flake.nix` or `flake.lock`.
   - Separates unrestricted `packages.<system>` (evaluated by default `nix flake check` and eligible for Cachix `main`-only binary caching) from restricted `legacyPackages.<system>.restricted` (opt-in only, excluded from default checks and public binary caches).

## Consequences

- `artagon/homebrew-aitools` retains fast CI and a single `apm marketplace add artagon/homebrew-aitools` entry point.
- `artagon/homebrew-formal` enforces the same hardening bar as `homebrew-aitools` (loopback default binding, zero unsolicited telemetry/DNS verified via JVM DNS-spy, fail-closed wrappers, offline `--require-cosign --all-tags` provenance, and atomic per-formula companion docs PRs).
- `artagon/formal-nix` provides reproducible packages, dual-lane Lean shells (`lean` interactive via `elan` with `ELAN_GITHUB_TOKEN_SOURCE=none` vs. `lean-hermetic` pure `pkgs.leanPackages.lean4`), split `tlaplus` / `tlaplus-proof` shells, and hardened `quint` overriding `nixpkgs` `apalacheDist`.
