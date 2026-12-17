# Spec Delta: `unified-artagon-nix-flake`

## ADDED Requirements

### Requirement: Unified Multi-System Nix Flake (`artagon/artagon-nix`) Absorbing `formal-nix` & Legacy Templates
`artagon/artagon-nix` MUST become the single canonical multi-system Nix flake targeting `aarch64-darwin`, `aarch64-linux`, and `x86_64-linux`, promoting `artagon/formal-nix`'s directory auto-discovery architecture (`flake.nix`, `lib/`, `pkgs/`, `devshells/`, `checks/`, `templates/`, `restricted/`) and upgrading legacy `artagon-nix/templates/{java,c,cpp,rust}` from git-submodule symlinks into native `nix flake init -t github:artagon/artagon-nix#<template>` outputs alongside formal templates.

#### Scenario: Multi-system flake check passes and legacy `formal-nix` forwards cleanly
- **WHEN** `nix flake check` runs on `artagon/artagon-nix` across `aarch64-darwin`, `aarch64-linux`, and `x86_64-linux`, and a legacy consumer evaluates `github:artagon/formal-nix` during the 60–90 day deprecation window
- **THEN** all unrestricted `packages.<system>`, `devShells.<system>`, `templates`, and `checks.<system>` in `artagon/artagon-nix` MUST evaluate and pass offline without impure network fetches
- **AND** `artagon/formal-nix` MUST forward its `packages`, `devShells`, `templates`, `overlays`, and `legacyPackages.<system>.restricted` outputs cleanly to `github:artagon/artagon-nix`

### Requirement: Passive Bundling of Semver-Pinned `artagon/artagon-plugins` Inside Nix Packages & `devShells`
`artagon/artagon-nix` MUST declare `inputs.artagon-plugins = { url = "github:artagon/artagon-plugins/vX.Y.Z"; flake = false; }` pinned in `flake.lock` and expose `lib/mkBundledPlugin.nix` so tool packages passively stage `$out/share/artagon/plugins/artagon-<domain>/` (zero symlinks escaping the Nix store, zero live dotfile mutation) and `devShells.<system>.<domain>` exports `ARTAGON_PLUGINS_DIR` while printing a concise opt-in registration and `*-doctor.sh` hint.

#### Scenario: Nix package and devShell stage pinned plugins offline without mutating `$HOME`
- **WHEN** a user runs `nix build github:artagon/artagon-nix#dafny` or enters `nix develop github:artagon/artagon-nix#formal-dafny`
- **THEN** `$out/share/artagon/plugins/artagon-dafny/` MUST contain the exact immutable files from the `flake.lock`-pinned `artagon-plugins` release tag, and `devShell` MUST export `ARTAGON_PLUGINS_DIR` pointing to the bundled plugin store directory
- **AND** neither `nix build` nor `devShell` `shellHook` MAY modify `~/.claude*`, `~/.codex*`, `~/.gemini*`, `~/.config/*`, or execute `apm install` without explicit user invocation

### Requirement: Strict Preservation of `ADR-0002` Restricted-License Isolation & Cachix Exclusion
`artagon/artagon-nix` MUST preserve every `ADR-0002` guardrail: default `mkPkgs` MUST enforce `allowUnfree = false`; restricted Meta packages (`facebookresearch/{code-proof,leanified-hoare-logic,proofcert}`) MUST live strictly under `legacyPackages.<system>.restricted` with explicit `allowUnfreePredicate` opt-in and preserved verbatim `LICENSE`/`NOTICE` files; and CI MUST enforce that zero restricted store paths are evaluated by default `nix flake check` or pushed to Cachix.

#### Scenario: Cachix push gate blocks restricted store paths fail-closed
- **WHEN** `cache.yml` runs on `push` to `main` in `artagon/artagon-nix`
- **THEN** the CI gate MUST verify that the closure pushed to Cachix contains **zero** store paths derived from `legacyPackages.<system>.restricted` (exiting non-zero and aborting cache upload if any restricted derivation leaks into the push set)
- **AND** clean-room MIT `artagon-code-proof` plugin files bundled alongside documentation MUST contain zero copied Meta-licensed files
