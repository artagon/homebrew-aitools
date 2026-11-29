# `artagon-squeez`

Portable agent skill for [`claudioemmanuel/squeez`](https://github.com/claudioemmanuel/squeez) (`artagon/aitools/squeez` `1.50.x`): on-demand command output compression, `.squeez/filters.ini` rule authoring, `squeez mcp` stash retrieval, and coexistence with `rtk`.

## Installation

```bash
brew install artagon/aitools/squeez
apm install artagon/homebrew-aitools/plugins/artagon-squeez
```

Installing or loading this plugin registers no hooks, no MCP servers, and no background processes. The `artagon/aitools/squeez` build defaults to `auto_compress_md = false`, `persona = off`, and `wrap_bash = false` both unconfigured and after `squeez setup`.

## Skill Roster

| Skill | Scope |
| --- | --- |
| [`squeez`](skills/squeez/SKILL.md) | On-demand `squeez wrap` / `filter`, dry-run Markdown compression, diagnostics, `squeez mcp` 18-tool stdio server, and `rtk` coexistence |
