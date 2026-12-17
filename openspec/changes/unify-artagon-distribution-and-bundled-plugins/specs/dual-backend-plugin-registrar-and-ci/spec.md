# Spec Delta: `dual-backend-plugin-registrar-and-ci`

## ADDED Requirements

### Requirement: Dual-Backend `aitools-skills` Plugin Registrar (Homebrew + Nix)
`artagon/aitools-skills` MUST discover passively bundled plugins from **both** Homebrew (`$(brew --prefix)/opt/*/share/*/plugins/` matching `artagon/artagon` receipts, with backward-compatible recognition for legacy `artagon/aitools` receipts) **and** Nix (`$ARTAGON_PLUGINS_DIR` and `$NIX_PROFILES/share/artagon/plugins/`), supporting `--dry-run`, `--offline`, and explicit per-harness registration across Claude Code, Codex, Antigravity (`agy`), and Copilot CLI.

#### Scenario: Offline registrar discovers Homebrew and Nix bundled plugins and fails closed on collisions
- **WHEN** a user runs `aitools-skills sync --source auto --dry-run` (or `--source homebrew` / `--source nix`) in an isolated test `$HOME` containing bundled plugins from `artagon/artagon` Homebrew `pkgshare` and/or Nix `$ARTAGON_PLUGINS_DIR`
- **THEN** `--dry-run` MUST report exact planned skill/plugin registrations with zero writes to disk, and non-dry-run registration MUST write only to explicitly requested target directories
- **AND** if two installed backends provide conflicting versions of the same plugin without an explicit `--source` preference or `--force`, or if an existing target path is a foreign unmanaged symlink/file, the CLI MUST fail closed with a non-zero exit code and zero partial mutations

### Requirement: Shared SHA-Pinned CI & Provenance Workflows (`artagon/artagon-workflows`)
`artagon/artagon-workflows` MUST host parameterized reusable workflows and scripts for Homebrew tap CI/provenance/docs, OpenAPM 4-harness plugin validation, and Nix checks with Cachix exclusion. Callers MUST pin reusable workflows by 40-hex commit SHA, set workflow-level `permissions: {}`, avoid `pull_request_target`/`workflow_run`, and validate `env:` inputs in `/bin/bash` 3.2.

#### Scenario: Shared workflows pass static security gates and maintain caller-bound OIDC provenance
- **WHEN** `actionlint`, `zizmor --persona=auditor`, `ast-grep scan --config sgconfig.yml`, and Bash 3.2 + 5+ Bats suites run against `artagon/artagon-workflows` and its caller repos (`artagon-plugins`, `homebrew-artagon`, `artagon-nix`)
- **THEN** zero workflow-injection (`${{ }}` inside `run:`), unpinned `uses:`, or dangerous-trigger findings MAY occur
- **AND** OIDC bottle signing MUST bind provenance strictly to the calling tap's `refs/heads/main` identity so cross-tap artifact substitution is rejected

### Requirement: Automated Weekly Homebrew-vs-Nix Upstream Version Parity Check
`artagon/artagon-workflows` MUST provide a scheduled weekly version-parity check comparing overlapping upstream tool versions pinned in `artagon/homebrew-artagon` (`Formula/*.rb`) and `artagon/artagon-nix` (`pkgs/**`) for shared tools (`dafny`, `z3@4.16`, `apalache`, `tlaplus`, `tree-sitter-*`, `lean-lsp-mcp`, `lean-probe`) and emitting a structured drift summary without auto-mutating `main`.

#### Scenario: Version drift between Homebrew and Nix is surfaced deterministically
- **WHEN** a formula in `artagon/homebrew-artagon` advances ahead of its paired derivation in `artagon/artagon-nix` (or vice versa)
- **THEN** the scheduled parity workflow MUST report the exact tool name, Homebrew version, Nix version, and source file paths in structured JSON/Markdown output so maintainers can align pins deliberately
