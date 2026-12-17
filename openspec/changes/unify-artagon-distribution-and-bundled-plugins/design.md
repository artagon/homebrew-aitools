# Design: Unified Artagon Distribution & Bundled 4-Harness Plugins

## Goals / Non-Goals

### Goals
- Unify Artagon's active Homebrew, Nix, and coding-agent plugin distribution into **4 clean repositories** (`artagon/artagon-plugins`, `artagon/homebrew-artagon`, `artagon/artagon-nix`, `artagon/artagon-workflows`) with zero duplicated tap automation.
- Make **two-way plugin + package bundling** first-class across both Homebrew and Nix:
  - **Plugin-first:** Installing a plugin from `artagon/artagon-plugins` gives the agent `<domain>-setup`, read-only JSON `<domain>-doctor.sh`, and opt-in instructions to install and configure either Homebrew or Nix packages on the user's machine.
  - **Package-first:** Installing a Homebrew formula (`artagon/artagon/<pkg>`) or Nix package/devShell (`github:artagon/artagon-nix#<pkg>`) passively stages the exact same semver-pinned plugin offline under `pkgshare/plugins/` or `$out/share/artagon/plugins/` with zero live dotfile mutation.
- Enable **zero-prerequisite onboarding** for users with neither Nix nor Homebrew via standalone `plugins/artagon-nix/` and `plugins/artagon-homebrew/` bootstrap plugins (with corporate/MDM fallback paths).
- Preserve all security, provenance, non-invasiveness, Bash 3.2, and `ADR-0002` restricted-license invariants.

### Non-Goals
- Touching or consolidating legacy one-off Java taps (`homebrew-jdkvalhalla`, `homebrew-jdk26ea`, `homebrew-jextract`).
- Merging Homebrew and Nix into one single Git repository (avoids daily `autobump.yml` churn invalidating Nix flake source hashes).
- Executing silent `sudo`, `curl | sh`, or dotfile mutations during `brew install`, `nix build`, `nix develop`, or skill invocations.

## Component Topology

```mermaid
flowchart LR
  WF["artagon/artagon-workflows\n(SHA-pinned CI, provenance,\nplugin-validate, parity)"]

  PL["artagon/artagon-plugins\n(Semver vX.Y.Z 4-Harness +\nOpenAPM Marketplace:\nartagon-nix, artagon-homebrew,\n21+ tool/formal plugins)"]

  HB["artagon/homebrew-artagon\n(101 tools: AI + Formal + Casks,\ncard catalog, pkgshare/plugins,\nSLSA v1 + cosign v3)"]

  NX["artagon/artagon-nix\n(Multi-system Nix flake:\nformal + templates + ai pkgs,\n$out/share/artagon/plugins,\nrestricted/ + Cachix gate)"]

  REG["artagon/aitools-skills\n(Dual-backend offline registrar:\nHomebrew pkgshare + Nix store)"]

  LEG_HB["Legacy taps:\nhomebrew-aitools\nhomebrew-formal\n(tap_migrations.json -> archive)"]
  LEG_NX["Legacy flake:\nformal-nix\n(forwarding flake -> archive)"]

  WF -. "reusable workflows" .-> PL
  WF -. "reusable workflows" .-> HB
  WF -. "reusable workflows" .-> NX
  PL -- "vX.Y.Z tarball + sha256" --> HB
  PL -- "vX.Y.Z flake input" --> NX
  HB -- "pkgshare/plugins/" --> REG
  NX -- "ARTAGON_PLUGINS_DIR" --> REG
  LEG_HB -. "tap_migrations.json" .-> HB
  LEG_NX -. "forwards outputs" .-> NX
```

## Security & Trust Boundaries

1. **Zero live dotfile or privilege mutation by default:** `brew install`, `nix build`, `nix develop`, and `*-doctor.sh` MUST NEVER write to `~/.claude*`, `~/.codex*`, `~/.gemini*`, `~/.config/*`, `~/.hammerspoon`, `~/.homebrew/trust.json`, `~/.sigstore`, `/etc/nix/nix.conf`, or invoke `sudo`/`curl | sh`. All installations and harness edits require explicit user consent through `*-setup` skills or explicit CLI invocations (`aitools-skills`, `apm install`).
2. **Caller-bound OIDC bottle provenance:** Moving shared scripts into `artagon/artagon-workflows` MUST preserve `.github/workflows/sign-bottles.yml@refs/heads/main` identity binding strictly to `artagon/homebrew-artagon`. `verify-provenance.sh` MUST fail closed on cross-tap bundles (negative fixture tests against legacy `aitools` and `formal` bundles).
3. **Clean-room MIT vs. restricted-license boundary (`ADR-0002`):** `artagon/artagon-plugins` and `artagon/homebrew-artagon` remain strictly clean-room for `artagon-code-proof` (MIT, zero copied Meta source/prompts). Restricted `facebookresearch/*` packages remain exclusively inside `artagon/artagon-nix` `legacyPackages.<system>.restricted` with `allowUnfree = false` default and an explicit CI Cachix exclusion gate.
4. **Symlink, PII, and Bash 3.2 hardening:** All plugin, doctor, and tap scripts target macOS `/bin/bash` 3.2 with `set -euo pipefail`, zero symlinks in distributed plugin or card trees, zero PII paths, loopback-only local daemons (`127.0.0.1`), and blocked upstream self-updaters (`exit 2`).

## Key Decisions with Alternatives Rejected

| Decision | Choice | Rejected Alternative(s) & Reason |
| :--- | :--- | :--- |
| **Plugin hosting** | Dedicated **`artagon/artagon-plugins`** with semver tags (`vX.Y.Z`) | **Keep `plugins/` inside `homebrew-artagon` (Variant 2):** rejected because per-formula bottle tags (`ripwire-0.7.1`) collide with plugin semver tags, Pattern 3 formulae cannot pin their own commit SHA, and Nix-only users without Homebrew must clone a large Homebrew tap just to obtain `artagon-nix`. |
| **Homebrew vs. Nix repo split** | **2 separate distribution repos** (`homebrew-artagon` + `artagon-nix`) | **1 single polyglot monorepo:** rejected because daily `autobump.yml` Homebrew bottle commits continuously churn Nix's `self` tree hash and couple unrelated CI pipelines. |
| **Umbrella tap name** | **`artagon/homebrew-artagon`** with `tap_migrations.json` on both `homebrew-aitools` and `homebrew-formal` | **Expand `homebrew-aitools`:** rejected by operator preference for a neutral umbrella name covering AI tools, formal verification, and future non-AI toolchains. |
| **Java taps** | Explicitly out of scope (`homebrew-jdkvalhalla`, `homebrew-jdk26ea`, `homebrew-jextract` untouched) | **Fold into unified tap:** rejected because the Java EA taps are one-off utilities with distinct lifecycle needs. |
| **Zero-Nix onboarding** | Standalone **`plugins/artagon-nix/`** (and **`plugins/artagon-homebrew/`**) in `artagon/artagon-plugins` | **Require Nix before installing Nix plugin:** rejected as a circular bootstrap dependency; pure Markdown + Bash 3.2 doctor breaks the cycle and supports MDM container/Homebrew fallbacks. |

## Risks / Trade-offs

- **One-time bottle re-signing (`101` tools in `homebrew-artagon`):** Migrating `79` AI formulae + `15` formal formulae requires staged `publish.yml` batches (`macos-26` + `ubuntu-24.04` + `ubuntu-24.04-arm`) so every bottle carries fresh `artagon/homebrew-artagon` OIDC attestations. *Mitigation:* Migrate in domain batches of 5–10 formulae via `plan-ci.sh` sharding while legacy taps remain live and untouched until all bottles are published and verified.
- **Marketplace URL transition (`homebrew-aitools` -> `artagon-plugins`):** Existing Claude/Codex/Copilot/OpenAPM subscribers pointing at `artagon/homebrew-aitools` must update their marketplace URL once. *Mitigation:* Keep `homebrew-aitools` readable with a clear deprecation banner and migration one-liner for 60–90 days before archival.
- **`tap_migrations.json` behavior on dual-packaged casks (`agency-agents`, `deeptutor`):** Verify Homebrew's `tap_migrations.json` handling for same-named formula + cask pairs during `U6.1` before archiving `homebrew-aitools`.
- **Upstream version drift between Homebrew and Nix:** Decoupled repos can drift on shared tool versions (`dafny`, `apalache`, `tlaplus`, `tree-sitter-*`). *Mitigation:* Weekly automated parity check in `artagon/artagon-workflows` (`U5.2`).

## Migration Plan

1. **Phase 0 (`U1.1`):** Ratify ADR-0003 and approve this OpenSpec proposal (zero repo mutations until approved).
2. **Phase 1 (`U1.2`):** Extract shared tap/plugin/Nix workflows and scripts into `artagon/artagon-workflows`.
3. **Phase 2 (`U2.1`–`U2.3`):** Launch `artagon/artagon-plugins`, migrate all 21 plugins, add `artagon-nix` and `artagon-homebrew` bootstrap plugins, standardize dual-backend `*-setup` skills across all plugins, and cut immutable tag `v1.0.0`.
4. **Phase 3 (`U3.1`–`U3.3`):** Unify `formal-nix` + legacy `artagon-nix` templates into `artagon/artagon-nix`, wire `lib/mkBundledPlugin.nix` at `artagon-plugins@v1.0.0`, and replace `formal-nix` with a thin forwarding flake.
5. **Phase 4 (`U4.1`–`U4.2`):** Bootstrap `artagon/homebrew-artagon`, migrate all `101` tools in staged `publish.yml` batches with `resource "artagon-plugins"` (`v1.0.0`) + per-package cards, and verify 3-platform bottles + offline provenance.
6. **Phase 5 (`U5.1`–`U6.2`):** Release dual-backend `aitools-skills`, enable weekly Homebrew-vs-Nix parity checks, migrate downstream consumers (Titan, `artagon-containers`, `artagon-site`), ship `tap_migrations.json` on `homebrew-aitools` and `homebrew-formal`, and archive legacy repos read-only after 60–90 days.

## Open Questions

1. **Cachix cache name for `artagon/artagon-nix`:** Reuse the existing `formal-nix` Cachix cache name or provision a unified `artagon-nix` Cachix cache with a transition window?
2. **`aitools-skills` binary naming:** Keep binary name `aitools-skills` (plus optional `artagon-skills` symlink alias) for backward compatibility, or rename the formula to `artagon-skills` in `artagon/homebrew-artagon`?
3. **Transition window length:** Confirm 60 vs. 90 days for `tap_migrations.json` and the `formal-nix` forwarding flake before read-only GitHub archival.
