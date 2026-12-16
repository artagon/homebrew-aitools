---
name: morfx
kind: formula
domain: code-search-ast-editing
sub_domain: Safe Editing MCP
order: 150
upstream_label: oxhq/morfx
upstream_url: https://github.com/oxhq/morfx
license: MIT
binaries: "`morfx mcp`, `morfx-file-query`, `morfx-file-replace`, `morfx-recipe`"
mcp_order: 50
mcp_transport: stdio
mcp_entrypoint: "`\"$PREFIX/opt/morfx/bin/morfx\" mcp`"
mcp_notes: "Use `--db` to select a local SQLite path. Omit `--auto-apply` to review each stage before the `apply` tool writes it."
---

# `morfx` (`artagon/aitools/morfx`)

The tap stages MCP edits by default and skips automatic project `.env` loading.

```sh
brew install artagon/aitools/morfx
```
