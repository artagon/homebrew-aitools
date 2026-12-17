---
name: ir
kind: formula
domain: memory-documents-compression
sub_domain: Document Search
order: 60
upstream_label: vlwkaos/ir
upstream_url: https://github.com/vlwkaos/ir
license: MIT
binaries: "`ir`, `ir mcp`"
mcp_order: 170
mcp_transport: stdio / HTTP
mcp_entrypoint: "`\"$PREFIX/opt/ir/bin/ir\" mcp`"
mcp_notes: "`IR_CONFIG_DIR` selects an isolated index. HTTP binds to loopback."
---

# `ir` (`artagon/aitools/ir`)

Locked Rust build with Metal on macOS and OpenMP on Linux. HTTP binds to loopback.

```sh
brew install artagon/aitools/ir
```
