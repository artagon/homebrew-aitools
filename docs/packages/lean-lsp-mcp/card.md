---
name: lean-lsp-mcp
kind: formula
domain: language-servers-formal
sub_domain: Lean 4 Proof MCP
order: 110
upstream_label: oOo0oOo/lean-lsp-mcp
upstream_url: https://github.com/oOo0oOo/lean-lsp-mcp
license: MIT
binaries: "`lean-lsp-mcp` stdio MCP server"
guide: docs/packages/lean-lsp-mcp/AGENTS.md
mcp_order: 220
mcp_transport: stdio
mcp_entrypoint: "`\"$PREFIX/opt/lean-lsp-mcp/bin/lean-lsp-mcp\"`"
mcp_notes: "Local-first Lean 4 LSP MCP (`ripgrep` on `PATH`); disables 4 remote search backends and forces `LEAN_LOOGLE_LOCAL_ONLY=true` unless opted in (`HOMEBREW_LEAN_LSP_MCP_REMOTE_SEARCH=1`); requires `elan-init`"
---

# `lean-lsp-mcp` (`artagon/aitools/lean-lsp-mcp`)

Source `uv` Python `3.13` build (`preserve_rpath`, `ripgrep` on `PATH`); unions all 4 remote search tools into `LEAN_MCP_DISABLED_TOOLS` (env and CLI `--disable-tools`) and enforces `LEAN_LOOGLE_LOCAL_ONLY=true` unless `HOMEBREW_LEAN_LSP_MCP_REMOTE_SEARCH=1`, rejects non-loopback `--host` (`exit 2`), stops flag scan at `--`; see [agent guide](AGENTS.md)

```sh
brew install artagon/aitools/lean-lsp-mcp
```
