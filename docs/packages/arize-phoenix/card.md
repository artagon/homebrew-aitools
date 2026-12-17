---
name: arize-phoenix
kind: formula
domain: evaluation-observability
sub_domain: Observability
order: 70
upstream_label: Arize-ai/phoenix
upstream_url: https://github.com/Arize-ai/phoenix
license: Elastic-2.0
binaries: "`phoenix`, `arize-phoenix`, `LICENSE`, `IP_NOTICE`, `pkgshare/{skills,plugins}`"
mcp_order: 300
mcp_transport: Streamable HTTP
mcp_entrypoint: "`http://127.0.0.1:6006/mcp`"
mcp_notes: "Served automatically when `phoenix serve` is running"
pkgshare_order: 220
pkgshare_assets: "`skills/phoenix-*`, `plugins/{claude,codex}`"
pkgshare_activation: "Symlink from `share/arize-phoenix/skills`"
---

# `arize-phoenix` (`artagon/aitools/arize-phoenix`)

Source `pnpm` `phoenix-ui` + `uv` workspace wheels; defaults `PHOENIX_HOST=127.0.0.1`, `PHOENIX_TELEMETRY_ENABLED=false`, and `PHOENIX_ALLOW_EXTERNAL_RESOURCES=false`

```sh
brew install artagon/aitools/arize-phoenix
```
