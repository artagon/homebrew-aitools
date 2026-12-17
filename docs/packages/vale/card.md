---
name: vale
kind: formula
domain: governance-hooks-build
sub_domain: Governance
order: 10
upstream_label: vale-cli/vale
upstream_url: https://github.com/vale-cli/vale
license: MIT
binaries: "`vale` CLI and stdio MCP, plus the four official Claude Code plugins"
mcp_order: 120
mcp_transport: stdio
mcp_entrypoint: "`\"$PREFIX/opt/vale/bin/vale\" mcp`"
mcp_notes: Uses project style configuration. The sync tool downloads configured packages and writes to the styles directory.
---

# `vale` (`artagon/aitools/vale`)

Pinned native release and agent marketplace. Lint with existing project styles. Plugin registration and package sync are explicit.

```sh
brew install artagon/aitools/vale
```
