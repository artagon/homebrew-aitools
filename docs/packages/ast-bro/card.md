---
name: ast-bro
kind: formula
domain: code-search-ast-editing
sub_domain: Safe Editing MCP
order: 140
upstream_label: aeroxy/ast-bro
upstream_url: https://github.com/aeroxy/ast-bro
license: MIT
binaries: "`ast-bro`, `ast-bro mcp`"
mcp_order: 40
mcp_transport: stdio
mcp_entrypoint: "`\"$PREFIX/opt/ast-bro/bin/ast-bro\" mcp`"
mcp_notes: Uses the bundled parser for structural edits.
---

# `ast-bro` (`artagon/aitools/ast-bro`)

Uses its own grammar. The wrapper requires TLS certificate verification for model downloads.

```sh
brew install artagon/aitools/ast-bro
```
