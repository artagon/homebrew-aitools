---
name: projections
kind: formula
domain: code-search-ast-editing
sub_domain: "Code Graphs & Review"
order: 50
upstream_label: githubnext/projections
upstream_url: https://github.com/githubnext/projections
license: MIT
binaries: "`projections` CLI, stdio MCP, and loopback viewer"
mcp_order: 110
mcp_transport: stdio
mcp_entrypoint: "`\"$PREFIX/opt/projections/bin/projections\" -C <repo> mcp --no-cache`"
mcp_notes: "Lists and compares repository projections. Leave `--trust` off for untrusted checkouts."
---

# `projections` (`artagon/aitools/projections`)

Native release for Apple Silicon and Intel macOS and ARM64 and x86-64 Linux. Compare structural changes in a configured projection. Some extractors require a project toolchain and explicit trust.

```sh
brew install artagon/aitools/projections
```
