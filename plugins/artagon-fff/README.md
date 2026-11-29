# artagon-fff

Portable agent skills for [`dmtrKovalenko/fff`](https://github.com/dmtrKovalenko/fff) (`fff-mcp` `0.11.x`): frecency-ranked, typo-tolerant file finding and warm grep over stdio MCP.

## Installation

```bash
brew install artagon/aitools/fff-mcp
apm install artagon/homebrew-aitools/plugins/artagon-fff
```

Installing or loading this plugin registers no hooks, no MCP servers, and no background scripts; `fff-mcp` watches files directly when registered by the user.

## Skills

| Skill | Use |
| --- | --- |
| [`fff-search`](skills/fff-search/SKILL.md) | `find_files`, `grep`, `multi_grep`, ranking behavior, and search-lane routing |
| [`fff-setup`](skills/fff-setup/SKILL.md) | Install, offline `--healthcheck`, stdio MCP registration, and cache/memory flags |
