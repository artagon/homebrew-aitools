---
name: fff-mcp
kind: formula
domain: code-search-ast-editing
sub_domain: Code Search
order: 90
upstream_label: dmtrKovalenko/fff
upstream_url: https://github.com/dmtrKovalenko/fff
license: MIT
binaries: "`fff-mcp` stdio MCP server"
mcp_order: 90
mcp_transport: stdio
mcp_entrypoint: "`\"$PREFIX/opt/fff-mcp/bin/fff-mcp\"`"
mcp_notes: "Wrapper injects `--no-update-check` automatically"
---

# `fff-mcp` (`artagon/aitools/fff-mcp`)

SHA-256-pinned release binary + tag `LICENSE`; wrapper automatically passes `--no-update-check`

```sh
brew install artagon/aitools/fff-mcp
```
