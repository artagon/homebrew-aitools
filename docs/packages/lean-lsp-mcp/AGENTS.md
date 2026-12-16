# `lean-lsp-mcp` (`artagon/aitools/lean-lsp-mcp`) — Agent Guide

- **Kind:** Homebrew Formula (`Formula/lean-lsp-mcp.rb`)
- **Upstream:** `https://github.com/oOo0oOo/lean-lsp-mcp` (`MIT`)
- **Binaries:** `lean-lsp-mcp` (stdio / loopback MCP server for Lean 4 via LSP)
- **Runtime dependencies:** `ripgrep` (automatically appended to `PATH` by the wrapper for `lean_local_search`)

`lean-lsp-mcp` exposes local Lean 4 LSP proof diagnostics, goal states, hover info, declarations, local project search, and build tools over MCP.

## Prerequisites & Local State

- **Lean 4 toolchain:** Install `elan-init` (`brew install elan-init`) so `lean` and `lake` are on `PATH`.
- **No dotfile edits:** Installing the formula never edits Claude, Codex, Antigravity, or Copilot configs.

## Defaults: Upstream vs. Tap-Hardened

| Behavior | Upstream Default | Tap (`artagon/aitools`) Default |
| :--- | :--- | :--- |
| Remote theorem-search backends | Enabled (`lean_leansearch`, `lean_leanfinder`, `lean_hammer_premise`, `lean_loogle`) | All four remote search tools are unioned into `LEAN_MCP_DISABLED_TOOLS` (from both env and CLI `--disable-tools` / prefix forms) and `LEAN_LOOGLE_LOCAL_ONLY=true` is enforced unless `HOMEBREW_LEAN_LSP_MCP_REMOTE_SEARCH=1` or `LEAN_LSP_MCP_REMOTE_SEARCH=1` is set |
| Non-loopback `--host` binding | Allowed | Rejected with `exit 2` for any host outside `127.0.0.1`, `localhost`, `::1`, or `[::1]` (including `argparse` prefix abbreviations such as `--ho`) unless `HOMEBREW_LEAN_LSP_MCP_ALLOW_NON_LOOPBACK=1` or `LEAN_LSP_MCP_ALLOW_NON_LOOPBACK=1` is set |
| Invalid boolean opt-in values | N/A | Prints a stderr warning and fails closed (`0`) |
| Telemetry & Python isolation | Unset | Wrapper exports `DO_NOT_TRACK=1`, `PYTHONNOUSERSITE=1`, `PYTHONUTF8=1` and appends Homebrew `ripgrep` to `PATH` |
| End-of-options marker (`--`) | Handled by Python `argparse` | Wrapper stops flag scanning at `--` so positional arguments pass through untouched |

## Opt-In Setup & Agent Rules

1. **Install with attestation verification:**
   ```sh
   HOMEBREW_VERIFY_ATTESTATIONS=1 brew install artagon/aitools/lean-lsp-mcp
   ```
2. **Register local stdio MCP server explicitly:**
   ```sh
   "$(brew --prefix artagon/aitools/lean-lsp-mcp)/bin/lean-lsp-mcp"
   ```
3. **Opt in to remote theorem search only when explicitly approved:**
   ```sh
   HOMEBREW_LEAN_LSP_MCP_REMOTE_SEARCH=1 "$(brew --prefix artagon/aitools/lean-lsp-mcp)/bin/lean-lsp-mcp"
   ```
4. **Upgrade strictly through Homebrew:** Run `brew upgrade artagon/aitools/lean-lsp-mcp`.
