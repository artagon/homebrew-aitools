---
name: agenthooks
kind: formula
domain: governance-hooks-build
sub_domain: Security Hooks
order: 30
upstream_label: speakeasy-api/agenthooks
upstream_url: https://github.com/speakeasy-api/agenthooks
license: MIT
binaries: "`agenthooks-secretguard`, Go module + `DESIGN.md` + `examples/` in `pkgshare`"
---

# `agenthooks` (`artagon/aitools/agenthooks`)

Source Go build (`CGO_ENABLED=0`) disabling `claude`/`codex mcp list` subprocess probes (`WithoutMCPListFallback`); masks detected secrets and blocks `update`/`self-update`/`upgrade` (`exit 2`)

```sh
brew install artagon/aitools/agenthooks
```
