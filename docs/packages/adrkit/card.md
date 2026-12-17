---
name: adrkit
kind: formula
domain: governance-hooks-build
sub_domain: Governance
order: 20
upstream_label: mbeacom/adrkit
upstream_url: https://github.com/mbeacom/adrkit
license: Apache-2.0
binaries: "`adr`, `adrkit`, `adrkit-mcp`, completions, `pkgshare/skills`"
mcp_order: 270
mcp_transport: stdio
mcp_entrypoint: "`\"$PREFIX/opt/adrkit/bin/adrkit-mcp\"`"
mcp_notes: "Local `docs/adr` governance server"
pkgshare_order: 70
pkgshare_assets: "`skills/` (`decision-memory`, ADR workflows)"
pkgshare_activation: "Symlink or `agentsync` / `skillfile`"
---

# `adrkit` (`artagon/aitools/adrkit`)

Source `bun` build targeting Homebrew `node` (`conflicts_with "adr-tools"`); local `docs/adr` governance

```sh
brew install artagon/aitools/adrkit
```
