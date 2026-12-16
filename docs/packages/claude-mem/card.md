---
name: claude-mem
kind: formula
domain: memory-documents-compression
sub_domain: Agent Memory
order: 30
upstream_label: thedotmack/claude-mem
upstream_url: https://github.com/thedotmack/claude-mem
license: Apache-2.0
binaries: "`claude-mem`, `claude-mem-mcp`, `NOTICE`, `pkgshare/{plugin,skills,hooks,modes}`"
mcp_order: 150
mcp_transport: stdio / HTTP
mcp_entrypoint: "`\"$PREFIX/opt/claude-mem/bin/claude-mem-mcp\"`"
mcp_notes: "Pass `--http` for loopback `127.0.0.1`; scrubs ambient `*_API_KEY` unless `CLAUDE_MEM_ALLOW_API_KEYS=1`"
pkgshare_order: 100
pkgshare_assets: "`plugin/`, `skills/mem-search/SKILL.md`, `hooks/`, `modes/`"
pkgshare_activation: "`claude --plugin-dir $(brew --prefix artagon/aitools/claude-mem)/share/claude-mem/plugin` or symlink"
---

# `claude-mem` (`artagon/aitools/claude-mem`)

Source TypeScript/esbuild/Vite + frozen `plugin/bun.lock` build linking `tree-sitter-cli` and pruning foreign `prebuilds/*`; loopback `127.0.0.1`, PostHog/auto-update disabled, ambient `*_API_KEY` scrubbed unless `CLAUDE_MEM_ALLOW_API_KEYS=1`, `update`/`upgrade`/`self-update` blocked (`exit 2`)

```sh
brew install artagon/aitools/claude-mem
```
