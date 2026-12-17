---
name: nats-server
kind: formula
domain: orchestration-messaging-workspaces
sub_domain: Event Bus
order: 70
upstream_label: nats-io/nats-server
upstream_url: https://github.com/nats-io/nats-server
license: Apache-2.0
binaries: "`nats-server`, `libexec/bin/nats-bind-preflight`"
---

# `nats-server` (`artagon/aitools/nats-server`)

Offline Go source build (`def fetch`, no `service do`); preflight resolves client address/port independently (`127.0.0.1`/`4222`), rejects blank CLI bind addresses and duplicate top-level config setters (`exit 78`), and defaults JetStream `--store_dir` under XDG state

```sh
brew install artagon/aitools/nats-server
```
