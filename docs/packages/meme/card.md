---
name: meme
kind: formula
domain: memory-documents-compression
sub_domain: Document Search
order: 80
upstream_label: qntx/meme
upstream_url: https://github.com/qntx/meme
license: MIT OR Apache-2.0
binaries: "`meme`, `meme mcp`"
mcp_order: 190
mcp_transport: stdio / HTTP
mcp_entrypoint: "`\"$PREFIX/opt/meme/bin/meme\" mcp`"
mcp_notes: The default HTTP host is localhost.
---

# `meme` (`artagon/aitools/meme`)

Pinned native release. Linux requires glibc 2.39 or later.

```sh
brew install artagon/aitools/meme
```
