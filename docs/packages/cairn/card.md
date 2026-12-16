---
name: cairn
kind: formula
domain: orchestration-messaging-workspaces
sub_domain: Orchestration
order: 30
upstream_label: oritera/Cairn
upstream_url: https://github.com/oritera/Cairn
license: AGPL-3.0-only
binaries: "`cairn` (`serve`, `dispatch`), `pkgshare/{examples,docs,skills}`"
pkgshare_order: 140
pkgshare_assets: "`skills/tsec-actions/SKILL.md`, `examples/dispatch*.yaml`, `docs/specs/`"
pkgshare_activation: "Symlink skill or pass `--config` to `cairn dispatch`"
---

# `cairn` (`artagon/aitools/cairn`)

Source `uv` Python `3.13` build (`preserve_rpath`) stripping upstream Aliyun PyPI mirror/lockfile; `cairn serve` binds `127.0.0.1:8000`, exports `DO_NOT_TRACK=1`, and blocks `update`/`self-update`/`upgrade` (`exit 2`)

```sh
brew install artagon/aitools/cairn
```
