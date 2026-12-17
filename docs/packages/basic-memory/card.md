---
name: basic-memory
kind: formula
domain: memory-documents-compression
sub_domain: Agent Memory
order: 10
upstream_label: basicmachines-co/basic-memory
upstream_url: https://github.com/basicmachines-co/basic-memory
license: AGPL-3.0-or-later
binaries: "`basic-memory`, `bm`, `pkgshare/{skills,apm/basic-memory,plugins/artagon-basic-memory}`"
mcp_order: 130
mcp_transport: stdio
mcp_entrypoint: "`\"$PREFIX/opt/basic-memory/bin/basic-memory\" mcp`"
mcp_notes: "Local Markdown knowledge graph (`stdio` only)"
pkgshare_order: 80
pkgshare_assets: "`skills/{memory-*,basic-memory}`, `apm/basic-memory/{apm.yml,skills/}`, `plugins/artagon-basic-memory/`"
pkgshare_activation: "`aitools-skills sync --tap artagon/aitools --formula basic-memory`, `apm install`, or symlink"
---

# `basic-memory` (`artagon/aitools/basic-memory`)

Source `uv` Python `3.13` build (`preserve_rpath`); forces `BASIC_MEMORY_FORCE_LOCAL=true`, disables promos/Logfire, and blocks `cloud`, `update`, and HTTP/SSE transports

```sh
brew install artagon/aitools/basic-memory
```
