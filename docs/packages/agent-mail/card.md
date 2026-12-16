---
name: agent-mail
kind: formula
domain: orchestration-messaging-workspaces
sub_domain: Messaging
order: 40
upstream_label: Dicklesworthstone/mcp_agent_mail_rust
upstream_url: https://github.com/Dicklesworthstone/mcp_agent_mail_rust
license: ":cannot_represent — MIT + Rider"
binaries: "`mcp-agent-mail`, `am`, `LICENSE`, `pkgshare/skills/agent-mail`"
mcp_order: 250
mcp_transport: stdio / HTTP
mcp_entrypoint: "`\"$PREFIX/opt/agent-mail/bin/mcp-agent-mail\"`"
mcp_notes: "Or `\"$PREFIX/opt/agent-mail/bin/am\" serve-http`"
pkgshare_order: 260
pkgshare_assets: "`skills/agent-mail/SKILL.md`"
pkgshare_activation: "`./scripts/install-agent-skills.sh --tool agent-mail --claude --codex --agy` or symlink"
---

# `agent-mail` (`artagon/aitools/agent-mail`)

SHA-256-pinned archive; wraps both `am` and `mcp-agent-mail` to default `HTTP_HOST=127.0.0.1`, `CONVERT_IMAGES=false`, `DO_NOT_TRACK=1`, and block `self-update`/`update` (`exit 2`) while preserving `am upgrade`

```sh
brew install artagon/aitools/agent-mail
```
