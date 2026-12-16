---
name: rust-fs-mcp
kind: formula
domain: code-search-ast-editing
sub_domain: Safe Editing MCP
order: 130
upstream_label: jungho-dev/rust-fs-mcp
upstream_url: https://github.com/jungho-dev/rust-fs-mcp
license: Apache-2.0
binaries: "`rust-fs-mcp`"
mcp_order: 30
mcp_transport: stdio
mcp_entrypoint: "`\"$PREFIX/opt/rust-fs-mcp/bin/rust-fs-mcp\"`"
mcp_notes: "Select the engine with `RUST_FS_MCP_AST_GREP`. Set `dryRun: true` and verify `expectedReplacements`."
---

# `rust-fs-mcp` (`artagon/aitools/rust-fs-mcp`)

Batch replacements support previews and match counts. AST mode defaults to the tap's Valhalla engine.

```sh
brew install artagon/aitools/rust-fs-mcp
```
