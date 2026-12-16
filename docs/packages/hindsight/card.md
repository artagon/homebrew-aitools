---
name: hindsight
kind: formula
domain: memory-documents-compression
sub_domain: Agent Memory
order: 20
upstream_label: vectorize-io/hindsight
upstream_url: https://github.com/vectorize-io/hindsight
license: MIT
binaries: "`hindsight`, `hindsight-mcp`, `hindsight-coding-agents`, `pkgshare/{skills,apm/hindsight,plugins/artagon-hindsight}`"
mcp_order: 140
mcp_transport: stdio
mcp_entrypoint: "`\"$PREFIX/opt/hindsight/bin/hindsight-mcp\"`"
mcp_notes: "Requires `HINDSIGHT_MCP_HARNESS=<claude-code\\|codex\\|antigravity-cli>`; talks only to loopback `:8888`"
pkgshare_order: 90
pkgshare_assets: "`skills/{hindsight-*,hindsight}`, `apm/hindsight/{apm.yml,skills/}`, `plugins/artagon-hindsight/`"
pkgshare_activation: "`hindsight-coding-agents install <client> --server self-hosted`, `aitools-skills sync --tap artagon/aitools --formula hindsight`, or `apm install`"
---

# `hindsight` (`artagon/aitools/hindsight`)

Source Rust CLI + TypeScript/Node MCP bundle; compiled defaults bind `http://127.0.0.1:8888` (`self-hosted`, `autoUpdate=false`), reject non-loopback URLs and `cloud`/`update`, and require `HINDSIGHT_MCP_HARNESS`

```sh
brew install artagon/aitools/hindsight
```
