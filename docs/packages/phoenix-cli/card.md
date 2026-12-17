---
name: phoenix-cli
kind: formula
domain: evaluation-observability
sub_domain: Observability
order: 60
upstream_label: Arize-ai/phoenix
upstream_url: https://github.com/Arize-ai/phoenix
license: Apache-2.0
binaries: "`px`, `phoenix-cli`, `pxi`, `pkgshare/{skills,plugins}`"
pkgshare_order: 210
pkgshare_assets: "`skills/phoenix-{cli,error-analysis,evals,harbor,tracing}`, `plugins/{claude,codex}`"
pkgshare_activation: "Symlink from `share/phoenix-cli/skills`"
---

# `phoenix-cli` (`artagon/aitools/phoenix-cli`)

Source `pnpm` TypeScript build (`conflicts_with "pixie", "px"`); disables npm update checks, exports `SCARF_NO_ANALYTICS=true`, and blocks `px self update` (`exit 2`)

```sh
brew install artagon/aitools/phoenix-cli
```
