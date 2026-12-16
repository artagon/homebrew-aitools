---
name: agent-tincan
kind: formula
domain: orchestration-messaging-workspaces
sub_domain: Messaging
order: 50
upstream_label: mvanhorn/agent-tincan
upstream_url: https://github.com/mvanhorn/agent-tincan
license: MIT
binaries: "`tincan`, `tincan mcp`, `bash`/`zsh`/`fish` completions, `pkgshare/{extension,docs}`"
guide: docs/packages/agent-tincan/AGENTS.md
mcp_order: 260
mcp_transport: stdio
mcp_entrypoint: "`\"$PREFIX/opt/agent-tincan/bin/tincan\" mcp`"
mcp_notes: "Tailscale-based multi-agent relay, messaging, and task MCP bridge"
pkgshare_order: 290
pkgshare_assets: "`extension/` (unpacked Chrome extension), `docs/{agents.txt,llms.txt,quickstart.md,...}`"
pkgshare_activation: "Load unpacked extension in Chrome or point agents at `share/agent-tincan/docs/agents.txt`"
---

# `agent-tincan` (`artagon/aitools/agent-tincan`)

Offline pure-Go build (`CGO_ENABLED=0`, `def fetch` + `deny_network_access!`); exports `DO_NOT_TRACK=1`, blocks `tincan upgrade` and `relay-upgrade` (`exit 2`), and stages the unpacked Chrome extension and guides passively

```sh
brew install artagon/aitools/agent-tincan
```
