---
name: agent-beacon
kind: formula
domain: evaluation-observability
sub_domain: Observability
order: 90
upstream_label: Asymptote-Labs/agent-beacon
upstream_url: https://github.com/Asymptote-Labs/agent-beacon
license: MIT
binaries: "`beacon`, `beacon-hooks`, `beacon-otelcol`, completions, `LICENSE`, `LICENSE.litellm`, `pkgshare/{skills,apm/agent-beacon,plugins/artagon-agent-beacon,rules}`"
mcp_order: 310
mcp_transport: stdio
mcp_entrypoint: "`\"$PREFIX/opt/agent-beacon/bin/beacon\" mcp serve --transport stdio`"
mcp_notes: "Local cross-harness memory & traces; `BEACON_INTEL` and cloud ingest off by default"
pkgshare_order: 130
pkgshare_assets: "`skills/beacon-{setup,memory-recall,memory-distill,memory-promote,lens-create,session-handoff}`, `apm/agent-beacon/{apm.yml,skills/}`, `plugins/artagon-agent-beacon/`, `rules/`"
pkgshare_activation: "`aitools-skills sync --tap artagon/aitools --formula agent-beacon`, `beacon rules add`, or `apm install`"
---

# `agent-beacon` (`artagon/aitools/agent-beacon`)

Source Go build (`CGO_ENABLED=0`) + OCB collector; PostHog telemetry, onboarding, Beacon Cloud ingest, Beacon Intel, and update checks off by default; loopback listeners (`127.0.0.1:4317/4318/13133/8765/8766`); blocks `beacon endpoint update*` (`exit 2`); opt-in `beacon endpoint install`

```sh
brew install artagon/aitools/agent-beacon
```
