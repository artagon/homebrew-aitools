---
name: gopls
kind: formula
domain: language-servers-formal
sub_domain: Go LSP
order: 50
upstream_label: golang/tools
upstream_url: https://github.com/golang/tools
license: BSD-3-Clause
binaries: "`gopls serve`, `gopls mcp`"
mcp_order: 200
mcp_transport: stdio
mcp_entrypoint: "`\"$PREFIX/opt/gopls/bin/gopls\" mcp`"
mcp_notes: Go rename returns a reviewable diff.
---

# `gopls` (`artagon/aitools/gopls`)

Offline Go source build after dependency fetch. The tap disables startup telemetry.

```sh
brew install artagon/aitools/gopls
```
