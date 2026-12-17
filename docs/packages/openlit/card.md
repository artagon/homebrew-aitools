---
name: openlit
kind: formula
domain: evaluation-observability
sub_domain: Observability
order: 80
upstream_label: openlit/openlit
upstream_url: https://github.com/openlit/openlit
license: Apache-2.0
binaries: "`openlit`, completions, `pkgshare/{plugins,agent-guides}`"
pkgshare_order: 230
pkgshare_assets: "`plugins/{claude-code,codex,cursor,opencode}`, `agent-guides/`"
pkgshare_activation: "`openlit coding install --vendor=<vendor> --dry-run`"
---

# `openlit` (`artagon/aitools/openlit`)

Source Go build; defaults OTLP HTTP to `http://127.0.0.1:4318` (`0600` `~/.config/openlit/config.env`); opt-in `openlit coding install`

```sh
brew install artagon/aitools/openlit
```
