---
name: tla-setup
description: "Audits and installs native TLA+ checkers (manyan, tla-rs, tla-mcp, tlx, tlauc), JVM/OCaml oracles (tlaplus TLC/SANY, Apalache, TLAPS, tlapm-mcp), Quint Apalache paths, and ExecutionStatisticsCollector telemetry suppression. Use when setting up TLA+ toolchains or wiring tla-mcp and tlapm-mcp across harnesses. Do not use for authoring specs (tla-model), model checking (tla-check), or TLAPS proofs (tla-proof)."
license: MIT
compatibility: "Requires Homebrew (artagon/formal) or Nix (artagon/formal-nix) for live setup; scripts/tla-doctor.sh is strictly read-only (mutations=none)."
metadata:
  owner: artagon
  version: "0.1.0"
  verified: "2026-12-16"
---

# TLA+ Toolchain & Zero-Network MCP Setup (`tla-setup`)

Skill marker: `artagon-tlaplus/tla-setup/v1`.

Run a passive read-only preflight before installing native or JVM TLA+
toolchains, checking telemetry suppression, or configuring `tla-mcp` and
`tlapm-mcp`. Read [the five-surface harness install and MCP guide](references/install-harnesses.md)
for Claude Code, Codex, Antigravity (`agy`), GitHub Copilot CLI, and Copilot
cloud agent stanzas, trust gates, and limits.

## 1. Read-Only Preflight First

Run the bundled passive doctor script ([`scripts/tla-doctor.sh`](scripts/tla-doctor.sh),
resolved relative to this `SKILL.md`) before proposing any install or config change:

```bash
scripts/tla-doctor.sh --json
```

`tla-doctor.sh` checks native tools (`manyan`, `tla`, `tla-mcp`, `tlx`,
`tlauc`), JVM/OCaml oracles (`tlc`, `tlasany`, `apalache-mc`, `tlapm`,
`tlapm-mcp`), `quint` Apalache path posture, and `~/.tlaplus/esc.txt` telemetry
suppression without writing any files or making any network calls
(`"mutations": "none"`). On OpenAI Codex, `tla-setup` is explicit-only
(`$tla-setup`) via `agents/openai.yaml`.

## 2. Recommended Installation Lanes

### Homebrew (`artagon/formal`)

Always use fully qualified tap names (`artagon/formal/tlaplus-tlx` avoids
confusion with `homebrew/core/tlx`, an unrelated C++ library):

```bash
brew tap artagon/formal
# Fast native non-JVM tier:
brew install artagon/formal/manyan artagon/formal/tla-rs artagon/formal/tlaplus-tlx artagon/formal/tlauc
# Classic JVM/OCaml oracle tier:
brew install artagon/formal/tlaplus artagon/formal/apalache artagon/formal/tlaps artagon/formal/tlapm-mcp
```

### Nix Flake (`artagon/formal-nix`)

```bash
nix develop github:artagon/formal-nix#tlaplus
nix develop github:artagon/formal-nix#tlaplus-proof
```

## 3. Critical Telemetry & Security Hardening Rules

1. **`ExecutionStatisticsCollector` DNS/HTTP leak (`tlaplus`, `apalache`, `tlaps`):**
   - Never pass `-Dutil.ExecutionStatisticsCollector.id=NO_STATISTICS`: when
     `~/.tlaplus/esc.txt` is absent, upstream TLC still submits telemetry using
     literal `id=NO_STATISTICS`!
   - When `~/.tlaplus/esc.txt` is absent, upstream `tlc2.TLC`, `tlc2.REPL`, and
     `apalache-mc` perform an outbound DNS lookup to
     `tlaplus-execution-stats-collection01` via `isEnabled()` ->
     `getOptInDNSRecord()`.
   - `artagon/formal/tlaplus` and `artagon/formal/apalache` patch all three
     methods (`collect0()`, `isEnabled()`, `getOptInDNSRecord()`) default-off
     without touching `~/.tlaplus/esc.txt`. On unpatched upstream builds, only a
     user-approved `~/.tlaplus/esc.txt` whose first trimmed line equals
     `NO_STATISTICS` suppresses telemetry.
2. **`apalache-mc server` bind guard:** At `v0.63.0`, `apalache-mc server` lacks
   a `--host` flag and binds wildcard interfaces; Artagon wrappers reject
   `server` (`exit 2`) unless `APALACHE_ALLOW_WILDCARD_BIND=1` is explicitly set.
3. **`quint` Apalache path:** `homebrew/core/quint` downloads Apalache on demand
   during `quint verify`; never treat a Quint environment as offline unless
   `apalacheDist` is overridden with the patched Apalache build (as in
   `artagon/formal-nix`).
4. **TLAPS `--parser SANY` path-splitting guard:** Keep `--parser TLAPM` default
   until SANY launcher argument quoting is patched for spaced paths.

## Harmless invocation

Example: `tla-setup inspect installed native and JVM TLA+ checkers, MCP binaries, and telemetry status without modifying files`.

Run `scripts/tla-doctor.sh --json`, report missing tools, telemetry/Quint
warnings, and approval-gated install or MCP config steps, and report
`mutations=none`.

## Output contract

Return `tla-doctor.sh --json` results, telemetry suppression posture, exact
approval-gated install commands and stdio MCP stanzas, and skill marker
`artagon-tlaplus/tla-setup/v1`.
