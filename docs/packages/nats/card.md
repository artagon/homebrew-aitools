---
name: nats
kind: formula
domain: orchestration-messaging-workspaces
sub_domain: Event Bus
order: 60
upstream_label: nats-io/natscli
upstream_url: https://github.com/nats-io/natscli
license: Apache-2.0
binaries: "`nats`, `bash`/`zsh` completions, `pkgshare/skills/nats`"
pkgshare_order: 270
pkgshare_assets: "`skills/nats/SKILL.md`"
pkgshare_activation: "Symlink or `agentsync` / `skillfile`"
---

# `nats` (`artagon/aitools/nats`)

Offline Go source build (`def fetch` + `deny_network_access!`); wrapper injects `NATS_URL=nats://127.0.0.1:4222` only when no server/context flag, `NATS_URL`, `NATS_CONTEXT`, or saved `context.txt` is set

```sh
brew install artagon/aitools/nats
```
