---
name: paperclip
kind: formula
domain: orchestration-messaging-workspaces
sub_domain: Orchestration
order: 10
upstream_label: paperclipai/paperclip
upstream_url: https://github.com/paperclipai/paperclip
license: MIT
binaries: "`paperclipai` (CLI, React UI, embedded PostgreSQL 18, `paperclip-runnerd`), `pkgshare/skills`"
guide: docs/packages/paperclip/AGENTS.md
pkgshare_order: 350
pkgshare_assets: "`skills/{paperclip,paperclip-board,paperclip-create-agent,paperclip-lite,...}` (10 skills)"
pkgshare_activation: "Symlink from `share/paperclip/skills` or `aitools-skills` / `agentsync` / `skillfile`"
---

# `paperclip` (`artagon/aitools/paperclip`)

Official npm tarball build (`preserve_rpath`) deduplicating agent SDKs, staging native `@embedded-postgres` and `@openclaw/fs-safe` for the host, pruning foreign binaries/source maps/Linux `codex-resources/zsh`; unconditionally enforces `PAPERCLIP_TELEMETRY_DISABLED=1`, `DO_NOT_TRACK=1`, `PAPERCLIP_UPDATE_CHECK=0`, defaults `PAPERCLIP_ANNOUNCEMENTS_ENABLED=false` and loopback `127.0.0.1:3100`, and blocks `update`/`upgrade`/`self-update`/`install`/`uninstall` (`exit 2`)

```sh
brew install artagon/aitools/paperclip
```
