---
name: lean-setup
description: "Audits and installs Lean 4 toolchains (elan, lean, lake), hardened local-first lean-lsp-mcp and lean-probe stdio MCP servers, ELAN_GITHUB_TOKEN_SOURCE isolation, and optional lean-beam-mcp detection. Use when setting up Lean 4 or configuring Lean MCP servers across harnesses. Do not use for writing proofs (lean-prove), Lake builds (lake-project), or soundness audits (lean-audit)."
license: MIT
compatibility: "Requires Homebrew (homebrew/core elan-init + artagon/aitools lean-lsp-mcp and lean-probe) or Nix (artagon/formal-nix) for live setup; scripts/lean-doctor.sh is strictly read-only."
metadata:
  owner: artagon
  version: "0.1.0"
  verified: "2026-12-16"
---

# Lean 4 Toolchain & Local MCP Setup (`lean-setup`)

Skill marker: `artagon-lean/lean-setup/v1`.

Run a passive read-only preflight before installing `elan`, `lean-lsp-mcp`, or
`lean-probe`, or writing per-harness MCP configurations. Read
[the five-surface harness install and MCP guide](references/install-harnesses.md)
for exact stdio stanzas, trust gates, Codex `sandbox_mode`, and Copilot cloud
agent limits.

## 1. Read-Only Preflight First

Run the bundled passive doctor script ([`scripts/lean-doctor.sh`](scripts/lean-doctor.sh),
resolved relative to this `SKILL.md`) before proposing changes:

```bash
scripts/lean-doctor.sh --json
```

`lean-doctor.sh` checks `elan`, `lean`, `lake`, `ELAN_GITHUB_TOKEN_SOURCE`,
`lean-lsp-mcp`, `lean-probe`, optional `lean-beam-mcp`, and `leanchecker` with
zero file writes, zero network calls, and zero builds (`"mutations": "none"`).
On OpenAI Codex, `lean-setup` is explicit-only (`$lean-setup`) via
`agents/openai.yaml`. Every install or config edit requires explicit user
approval.

## 2. Recommended Installation Lanes

### Homebrew (`homebrew/core` + `artagon/aitools`)

```bash
brew install elan-init
brew tap artagon/aitools
brew trust --formula artagon/aitools/lean-lsp-mcp artagon/aitools/lean-probe
HOMEBREW_VERIFY_ATTESTATIONS=1 brew install artagon/aitools/lean-lsp-mcp artagon/aitools/lean-probe
```

### Nix Flake (`artagon/formal-nix`)

- **Interactive lane (`#lean`):** Ships `pkgs.elan` with
  `ELAN_GITHUB_TOKEN_SOURCE=none` + hardened `lean-lsp-mcp` and `lean-probe`,
  preserving upstream `Lean.githash` so `lake exe cache get` restores Mathlib
  caches cleanly.
- **Hermetic CI lane (`#lean-hermetic`):** Pure `pkgs.leanPackages.lean4`
  without network fetches.

```bash
nix develop github:artagon/formal-nix#lean
nix develop github:artagon/formal-nix#lean-hermetic
```

## 3. Hardening & Token-Isolation Controls

1. **`ELAN_GITHUB_TOKEN_SOURCE=none`:** Since `elan v4.5.0`, `elan` invokes
   `gh auth token` for non-`leanprover/lean4` origins when `GH_TOKEN`/`GITHUB_TOKEN`
   is unset. Export `ELAN_GITHUB_TOKEN_SOURCE=none` in isolated/hermetic shells.
2. **`artagon/aitools/lean-lsp-mcp` defaults:** Always unions all 4 remote search
   tools (`lean_leansearch`, `lean_leanfinder`, `lean_hammer_premise`,
   `lean_loogle`) into `LEAN_MCP_DISABLED_TOOLS`, sets
   `LEAN_LOOGLE_LOCAL_ONLY=true`, and rejects non-loopback `--host` (`exit 2`).
   Opt in to remote search only explicitly via
   `HOMEBREW_LEAN_LSP_MCP_REMOTE_SEARCH=1` (or `LEAN_LSP_MCP_REMOTE_SEARCH=1`).
3. **`artagon/aitools/lean-probe` defaults:** Sets `LEAN_PROBE_AUTO_BUILD=0`,
   `LEAN_PROBE_ALLOW_REPL_DOWNLOAD=0`, `ELAN_GITHUB_TOKEN_SOURCE=none`, and
   `DO_NOT_TRACK=1`. Stage a local REPL in `.lake/packages/repl` or pass
   `LEAN_PROBE_LOCAL_REPL_PATH` for offline proving (or explicitly set
   `LEAN_PROBE_ALLOW_REPL_DOWNLOAD=1`).
4. **`lean-beam-mcp` note:** Upstream `elan v4.3.0+` adds `lean-beam` and
   `lean-beam-mcp` proxies, which `homebrew/core/elan-init` omits from its
   symlink list; `lean-doctor.sh` reports whether `lean-beam-mcp` is on `PATH`.

## 4. Verification Checklist

1. `scripts/lean-doctor.sh --json` reports `"mutations": "none"`, detected
   `lean`/`lake` versions, and installed MCP servers.
2. `lean-lsp-mcp --version` and `lean-probe --version` exit `0`.
3. Confirm `/mcp` lists `lean-lsp-mcp` and/or `lean-probe` connected in each
   configured local harness.

## Harmless invocation

Example: `lean-setup inspect my elan, Lean, Lake, lean-lsp-mcp, lean-probe, and lean-beam-mcp setup without modifying files`.

Run `scripts/lean-doctor.sh --json`, summarize missing binaries or
`ELAN_GITHUB_TOKEN_SOURCE` warnings, print exact approval-gated install and MCP
stanzas, and report `mutations=none`.

## Output contract

Return `lean-doctor.sh --json` findings, MCP hardening status, exact commands
or config stanzas requiring user approval, verification steps, and skill marker
`artagon-lean/lean-setup/v1`.
