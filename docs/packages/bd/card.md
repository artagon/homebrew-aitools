---
name: bd
kind: formula
domain: orchestration-messaging-workspaces
sub_domain: Task Graphs
order: 100
upstream_label: gastownhall/beads
upstream_url: https://github.com/gastownhall/beads
license: MIT
binaries: "`bd`, shell completions, `LICENSE`"
---

# `bd` (`artagon/aitools/bd`)

SHA-256-pinned archive with embedded pure-Go Dolt (`conflicts_with "beads"`); wrapper unconditionally forces `BD_DISABLE_METRICS=1`, `BD_DISABLE_EVENT_FLUSH=1`, `DOLT_METRICS_DISABLED=1`, and `DO_NOT_TRACK=1`

```sh
brew install artagon/aitools/bd
```
