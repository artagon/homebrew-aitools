---
name: dafny-setup
description: "Audits and installs Dafny on .NET 10 with pinned Z3 4.16.0 via Homebrew artagon/formal or formal-nix, suppresses .NET telemetry, and hardens dafny server log and runtime paths. Use when installing Dafny, troubleshooting Z3 solver mismatches, or checking toolchain readiness. Do not use for writing proofs (dafny-verify) or auditing .dfy soundness (dafny-audit)."
license: MIT
compatibility: "Requires Homebrew (artagon/formal) or Nix (artagon/formal-nix) for live installs; passive preflight scripts/dafny-doctor.sh makes zero file writes and zero network calls."
metadata:
  owner: artagon
  version: "0.1.0"
  verified: "2026-12-16"
---

# Dafny Toolchain Setup & Hardening (`dafny-setup`)

Skill marker: `artagon-dafny/dafny-setup/v1`.

Run a passive read-only preflight before installing or tuning Dafny, `.NET 10`,
and pinned `Z3 4.16.0`. Read [the five-surface harness install guide](references/install-harnesses.md)
for Claude Code, OpenAI Codex, Antigravity (`agy`), GitHub Copilot CLI, and
Copilot cloud agent setup, trust gates, and limits.

## 1. Read-Only Preflight First

Run the bundled passive doctor script ([`scripts/dafny-doctor.sh`](scripts/dafny-doctor.sh),
resolved relative to this `SKILL.md`) before proposing any install or config change:

```bash
scripts/dafny-doctor.sh --json
```

`dafny-doctor.sh` writes zero files, performs zero network calls, and runs zero
package builds (`"mutations": "none"`). On OpenAI Codex, `dafny-setup` is
explicit-only (`$dafny-setup`) via `agents/openai.yaml`. Every install or config
edit requires explicit user approval.

## 2. Recommended Installation Lanes

### Homebrew (`artagon/formal`)

`homebrew/core/dafny` was deprecated on `2026-11-10` due to EOL `.NET 8` and
links untested rolling `z3 5.5.0`. Install from `artagon/formal` with fully
qualified tap names:

```bash
brew tap artagon/formal
brew install artagon/formal/z3@4.16 artagon/formal/dafny
```

### Nix Flake (`artagon/formal-nix`)

Use the minimal verification shell (`.NET 10` + Dafny + pinned `z3_4_16`) or the
full multi-backend compilation shell (adds JDK, Node, Go, Python, Rust):

```bash
nix develop github:artagon/formal-nix#dafny
nix develop github:artagon/formal-nix#dafny-full
```

## 3. Solver Pinning & Hardening Checklist

1. **Z3 solver resolution order (`DafnyOptions.cs`):**
   - `--solver-path <path>` overrides everything.
   - Bundled solver `<dafnyBinDir>/z3/bin/z3-<DefaultZ3Version>` (`4.16.0` on
     `.NET 10` builds; `4.12.1` on `4.11.0`).
   - Fallback `z3` on `PATH` (rolling `z3 5.x` shifts SMT quantifier heuristics
     and `rlimit` stability). Always pin `z3@4.16` or pass `--solver-path`.
2. **`.NET` telemetry suppression:** Export `DOTNET_CLI_TELEMETRY_OPTOUT=1` and
   `DOTNET_NOLOGO=1` (built into the `artagon/formal/dafny` wrapper).
3. **Read-only store `dafny server` log path:** `LanguageServer.cs` defaults
   Serilog output to `%DAFNYLS_APP_DIR%/DafnyLanguageServer.log` near
   `Assembly.Location`, which fails in read-only `/nix/store` or Cellar trees.
   Pass `--log-location "${XDG_STATE_HOME:-$HOME/.local/state}/dafny"` when
   starting `dafny server`.
4. **Linux container named-mutex guard:** `.NET 10` on Linux requires an owned
   `0700` `XDG_RUNTIME_DIR` (never point directly at world-writable `/tmp`).
5. **No Dafny MCP bundled:** No production-grade persistent `dafny server` MCP
   server exists; run local `dafny` CLI and `dafny-audit.sh` directly.

## 4. Verification Checklist

1. `scripts/dafny-doctor.sh --json` reports `"mutations": "none"`, detected
   `dafny` version, `DOTNET_CLI_TELEMETRY_OPTOUT=1`, and a non-5.x Z3 solver.
2. `dafny --version` exits `0`.
3. Run `dafny resolve` and `dafny verify` on a minimal disposable `.dfy` probe.

## Harmless invocation

Example: `dafny-setup check my Dafny, .NET 10, and Z3 4.16 readiness without modifying anything`.

Run `scripts/dafny-doctor.sh --json`, summarize missing binaries or Z3/telemetry
warnings, list exact approval-gated install commands, and report `mutations=none`.

## Output contract

Return the `dafny-doctor.sh --json` findings, Z3 solver pinning status, `.NET`
hardening checks, approval-gated next commands, and skill marker
`artagon-dafny/dafny-setup/v1`.
