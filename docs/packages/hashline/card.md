---
name: hashline
kind: formula
domain: code-search-ast-editing
sub_domain: Safe Editing MCP
order: 110
upstream_label: quangdang46/hashline
upstream_url: https://github.com/quangdang46/hashline
license: MIT OR Apache-2.0
binaries: "`hashline` CLI + `hashline mcp` + `pkgshare/skills/hashline`"
mcp_order: 100
mcp_transport: stdio
mcp_entrypoint: "`\"$PREFIX/opt/hashline/bin/hashline\" mcp`"
mcp_notes: "Hash-anchored file read & patch tools"
pkgshare_order: 30
pkgshare_assets: "`skills/hashline/SKILL.md`"
pkgshare_activation: "Symlink or `agentsync` / `skillfile`"
---

# `hashline` (`artagon/aitools/hashline`)

The wrapper disables update checks and blocks the in-place updater. Use `brew upgrade artagon/aitools/hashline`.

```sh
brew install artagon/aitools/hashline
```
