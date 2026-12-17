---
name: autoswarm
kind: formula
domain: orchestration-messaging-workspaces
sub_domain: Orchestration
order: 20
upstream_label: HKUDS/AutoSwarm
upstream_url: https://github.com/HKUDS/AutoSwarm
license: MIT
binaries: "`autoswarm` (`desk`), `pkgshare/{skills/autoswarm,plugins/opencode}`"
pkgshare_order: 250
pkgshare_assets: "`skills/autoswarm`, `plugins/opencode`"
pkgshare_activation: "Opt-in `autoswarm setup --host <host>` (`codex`, `claude-code`, `opencode`, etc.)"
---

# `autoswarm` (`artagon/aitools/autoswarm`)

Source `uv` Python `3.13` build (`preserve_rpath`); patches `setup.py` to persist `opt_libexec` Python across upgrades, blocks `update`/`self-update`/`upgrade` (`exit 2`); opt-in `autoswarm setup --host <host>`

```sh
brew install artagon/aitools/autoswarm
```
