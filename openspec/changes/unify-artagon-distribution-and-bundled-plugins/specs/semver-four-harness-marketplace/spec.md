# Spec Delta: `semver-four-harness-marketplace`

## ADDED Requirements

### Requirement: Dedicated Semver 4-Harness & OpenAPM Plugin Repository (`artagon/artagon-plugins`)
Public Artagon agent plugins MUST live in `artagon/artagon-plugins` with immutable semantic version tags (`vMAJOR.MINOR.PATCH`) independent of Homebrew bottle tags. Each `plugins/artagon-<name>/` MUST keep M2b 4-harness manifest parity across Claude Code, Codex, Antigravity, and Copilot CLI and 1:1 registration across `apm.yml` and the three native marketplace catalogs.

#### Scenario: Downstream OpenAPM consumer pins a semver range and verifies clean offline packaging
- **WHEN** a downstream project declares `artagon/artagon-plugins/plugins/artagon-dafny#^1.0.0` in `apm.yml` and CI validates `artagon/artagon-plugins` at tag `v1.0.0`
- **THEN** `apm pack --offline --check-clean`, `apm marketplace validate`, `claude plugin validate`, and `agy plugin validate --json` MUST exit `0` with zero symlinks, zero banned files (no root `plugin.json`, `apm.yml`, `.mcp.json`, or `evals/`), and zero PII paths
- **AND** `apm install` resolves `v1.0.0` cleanly into `apm.lock.yaml` without unpinned-dependency warnings, while automatically accepting compatible `v1.x.y` updates on `apm update` and holding back breaking `v2.0.0` releases

#### Scenario: Antigravity manifest schema and clean-room MIT isolation are enforced fail-closed
- **WHEN** a plugin PR introduces `"skills"`, `"hooks"`, or `"agents"` inside `.antigravity-plugin/plugin.json`, omits `displayName` parity with `.codex-plugin/plugin.json`, adds a symlink under `plugins/`, or copies non-MIT Meta source files into `plugins/artagon-code-proof/`
- **THEN** `plugin-validate` CI MUST fail closed with a non-zero exit code identifying the exact manifest or clean-room license violation before merge or tagging

### Requirement: Standardized Dual-Backend `*-setup` Skill & Passive JSON Doctor Contract
Every tool or domain plugin MUST include an explicit-only `<domain>-setup` skill (`policy.allow_implicit_invocation: false`) shipping a pure `/bin/bash` 3.2 read-only `scripts/<domain>-doctor.sh` JSON diagnostic, `references/install-homebrew.md`, `references/install-nix.md`, and 5-surface `references/install-harnesses.md` (documenting `serverUrl` for Antigravity HTTP and `NOT_SUPPORTED` for Copilot cloud agent on host-local servers).

#### Scenario: Read-only doctor inspects host readiness without mutating files or requiring missing backends
- **WHEN** `scripts/<domain>-doctor.sh` runs under `/bin/bash` 3.2 (macOS) or Bash 5+ (Linux) on a machine where Homebrew, Nix, or target tool binaries are missing
- **THEN** the script MUST exit `0` for valid diagnostic emission (or documented non-zero only on invalid CLI flags), emit valid single-object JSON reporting detected `os`, `arch`, `brew_available`, `nix_available`, installed tool versions, MCP binary readiness, and actionable `next_steps`
- **AND** it MUST make zero network requests and zero writes to `$HOME`, `~/.claude*`, `~/.codex*`, `~/.gemini*`, `~/.config/*`, or project files

#### Scenario: Setup skill requires explicit operator approval before installing packages or modifying harness configs
- **WHEN** a user invokes `<domain>-setup` to install and configure a tool on their machine
- **THEN** the skill workflow MUST run `scripts/<domain>-doctor.sh` first, present the exact Homebrew (`artagon/artagon/<pkg>`) or Nix (`github:artagon/artagon-nix#<pkg>`) install commands and harness MCP/skill config diff for preview, and wait for explicit user approval before running package installations or writing harness configuration files
- **AND** if a plugin ships optional hooks, hooks MUST remain disabled/opt-in on install and execute with zero-fork fast paths on non-matching tool calls
