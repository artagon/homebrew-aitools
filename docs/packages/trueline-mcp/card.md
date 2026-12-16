---
name: trueline-mcp
kind: formula
domain: code-search-ast-editing
sub_domain: Safe Editing MCP
order: 120
upstream_label: rjkaes/trueline-mcp
upstream_url: https://github.com/rjkaes/trueline-mcp
license: Apache-2.0
binaries: "`trueline`, `trueline-mcp`"
mcp_order: 20
mcp_transport: stdio
mcp_entrypoint: "`\"$PREFIX/opt/trueline-mcp/bin/trueline-mcp\"`"
mcp_notes: "Shares range references with `trueline`. Use `dry_run: true` to preview."
---

# `trueline-mcp` (`artagon/aitools/trueline-mcp`)

Both entry points verify range references. The wrappers run the published Node bundles directly to avoid startup installs.

```sh
brew install artagon/aitools/trueline-mcp
```
