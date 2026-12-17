---
name: java-index
kind: formula
domain: language-servers-formal
sub_domain: Java LSP
order: 90
upstream_label: slgobinath/java-index
upstream_url: https://github.com/slgobinath/java-index
license: Apache-2.0
binaries: "`jindex lsp`, `jindex mcp`, `java-index`"
mcp_order: 210
mcp_transport: stdio
mcp_entrypoint: "`\"$PREFIX/opt/java-index/bin/jindex\" mcp --root <path>`"
mcp_notes: Shares the Java index with the LSP through a Unix socket.
---

# `java-index` (`artagon/aitools/java-index`)

Pinned native relay and JAR. Shares an index through a local Unix socket.

```sh
brew install artagon/aitools/java-index
```
