---
name: magpie
kind: formula
domain: coding-agents-companions
sub_domain: Subscription Gateway
order: 10
upstream_label: yetone/magpie
upstream_url: https://github.com/yetone/magpie
license: MIT
binaries: "`magpie`, `THIRD_PARTY_NOTICES`, `pkgshare/examples/subscription-only/setup-groups.sh`"
---

# `magpie` (`artagon/aitools/magpie`)

Source Go `packedassets` build (macOS WebKit tray + Linux static `nogui`); loopback `127.0.0.1:3425`, telemetry/auto-update/PII downloads disabled, API-key providers and paid credits blocked unless `MAGPIE_ALLOW_API_KEYS=1` / `MAGPIE_ALLOW_CREDITS=1`, `magpie update` blocked (`exit 2`)

```sh
brew install artagon/aitools/magpie
```
