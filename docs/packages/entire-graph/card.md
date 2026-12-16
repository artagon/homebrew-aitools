---
name: entire-graph
kind: formula
domain: code-search-ast-editing
sub_domain: "Code Graphs & Review"
order: 40
upstream_label: entireio/entire-graph
upstream_url: https://github.com/entireio/entire-graph
license: MIT
binaries: "`entire-graph`, `NOTICES`, `entire-plugin.yml`, `pkgshare/{skills,apm/entire-graph,plugins/artagon-entire-graph,.claude-plugin,hooks,scripts}`"
pkgshare_order: 20
pkgshare_assets: "`skills/entire-graph-{search,diff,setup,stats}`, `apm/entire-graph/{apm.yml,skills/}`, `plugins/artagon-entire-graph/`, `hooks/hooks.json`, `.claude-plugin/`, `scripts/`"
pkgshare_activation: "Opt-in `entire-graph setup --repo .`, `aitools-skills sync --tap artagon/aitools --formula entire-graph`, or `apm install`"
---

# `entire-graph` (`artagon/aitools/entire-graph`)

Source Go + CGO build (`CGO_ENABLED=1`) with standalone prompt-context hook fallback; strict no-egress static analysis (zero network/telemetry); opt-in `entire-graph setup --repo .`

```sh
brew install artagon/aitools/entire-graph
```
