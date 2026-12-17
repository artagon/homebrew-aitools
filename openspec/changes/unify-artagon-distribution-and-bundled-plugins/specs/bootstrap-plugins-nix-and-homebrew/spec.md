# Spec Delta: `bootstrap-plugins-nix-and-homebrew`

## ADDED Requirements

### Requirement: Zero-Prerequisite `plugins/artagon-nix/` Bootstrap Plugin
`artagon/artagon-plugins` MUST ship `plugins/artagon-nix/` installable on hosts with **zero** Nix binaries present. The plugin MUST provide an explicit-only `nix-setup` skill (`policy.allow_implicit_invocation: false`), a pure `/bin/bash` 3.2 read-only `scripts/nix-doctor.sh` script, `references/install-nix.md`, `references/install-harnesses.md`, `nix-devshell`, and `nix-troubleshoot`.

#### Scenario: Host without Nix runs `nix-doctor.sh` and receives safe opt-in install and fallback guidance
- **WHEN** a user without Nix installed invokes `nix-setup` and runs `scripts/nix-doctor.sh` on macOS (`arm64`/`x86_64`) or Linux (`arm64`/`x86_64`)
- **THEN** `scripts/nix-doctor.sh` MUST execute without requiring `nix`, `brew`, or `cachix` on `PATH` and emit valid JSON with `"nix_installed": false`, `"daemon_running": false`, `"flakes_enabled": false`, `"cachix_configured": false`, and detected host platform metadata
- **AND** `nix-setup` MUST NOT execute `curl | sh` or `sudo` automatically; it MUST present the verified Nix installer command, enumerate exact system changes (`/nix` volume/directory, daemon, `/etc/nix/nix.conf`, shell hooks) plus the exact uninstall command, configure `experimental-features = nix-command flakes` and optional Cachix only after explicit user confirmation, and verify completion by re-running `nix-doctor.sh` and `nix flake metadata github:artagon/artagon-nix`

#### Scenario: Corporate or MDM-restricted host cannot install Nix
- **WHEN** a user reports or `nix-doctor.sh` detects that Nix installation is blocked (no `sudo` privileges, read-only root/APFS MDM policy, or prohibited daemon)
- **THEN** `nix-setup` MUST offer documented non-Nix fallback paths without dead-ending: (a) `artagon/artagon` Homebrew packages for all unrestricted tools, (b) containerized Nix execution via Docker/Podman (`artagon/artagon-containers` or `nixos/nix` image) for Nix-only or `x86_64-linux` cert lanes, and (c) vendored source workflows where supported

### Requirement: Zero-Prerequisite `plugins/artagon-homebrew/` Bootstrap Plugin & Cross-Plugin Backend Handoff
`artagon/artagon-plugins` MUST ship a symmetric `plugins/artagon-homebrew/` plugin (`homebrew-setup`, `scripts/homebrew-doctor.sh`, `references/install-homebrew.md`, `references/install-harnesses.md`), and every tool plugin's `*-setup` skill MUST cleanly hand off to `artagon-nix` or `artagon-homebrew` whenever the user's preferred package manager is absent.

#### Scenario: Tool setup detects missing Nix on a dual-backend vs. Nix-only workflow
- **WHEN** a user runs a dual-backend setup skill (such as `dafny-setup` or `tla-setup`) or a Nix-required setup skill (such as `code-proof-setup`) on a machine where `nix` is absent
- **THEN** for dual-backend tools, the skill MUST offer immediate installation via Homebrew (`artagon/artagon/<pkg>`) when `brew` is available, or bootstrapping Nix via `artagon-nix` (`nix-setup`)
- **AND** for Nix-required lanes (such as `artagon/artagon-nix` `legacyPackages.<system>.restricted`), the skill MUST route the user to `artagon-nix` (`nix-setup`) or its container/vendored fallback rather than failing with an unhandled `nix: command not found` error

#### Scenario: Host without Homebrew bootstraps `artagon/artagon` tap with attestation verification
- **WHEN** a user without Homebrew invokes `homebrew-setup`
- **THEN** `scripts/homebrew-doctor.sh` MUST run read-only under `/bin/bash` 3.2 reporting `"brew_installed": false`, present the official Homebrew install command and `brew tap artagon/artagon` + `HOMEBREW_VERIFY_ATTESTATIONS=1` setup for explicit user approval, and never modify `~/.homebrew/trust.json` or shell profiles silently
