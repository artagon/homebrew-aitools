---
name: grooveseek
kind: formula
domain: memory-documents-compression
sub_domain: Document Search
order: 70
upstream_label: alphabet-h/grooveseek
upstream_url: https://github.com/alphabet-h/grooveseek
license: MIT OR Apache-2.0
binaries: "`groove`, `groove serve`"
mcp_order: 180
mcp_transport: stdio / HTTP
mcp_entrypoint: "`\"$PREFIX/opt/grooveseek/bin/groove\" serve --kb-path <path>`"
mcp_notes: "First launch can download the embedding model. Pass `--transport http` for loopback HTTP."
---

# `grooveseek` (`artagon/aitools/grooveseek`)

Pinned native release. Linux requires glibc 2.39 or later and OpenSSL 3.

```sh
brew install artagon/aitools/grooveseek
```
