---
name: ast-grep-mcp
kind: formula
domain: code-search-ast-editing
sub_domain: Safe Editing MCP
order: 100
upstream_label: spiritledsoftware/ast-grep-mcp
upstream_url: https://github.com/spiritledsoftware/ast-grep-mcp
license: MIT
binaries: "`ast-grep-mcp`"
mcp_order: 10
mcp_transport: stdio
mcp_entrypoint: "`\"$PREFIX/opt/ast-grep-mcp/bin/ast-grep-mcp\"`"
mcp_notes: "Uses the tap's ast-grep by default. Override with `AST_GREP_BIN`."
---

# `ast-grep-mcp` (`artagon/aitools/ast-grep-mcp`)

The Node server defaults to the tap's Valhalla engine. Set `apply: false` to preview a pattern or rule fix.

```sh
brew install artagon/aitools/ast-grep-mcp
```
