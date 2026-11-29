# `artagon-hindsight`

Portable agent skill for [`vectorize-io/hindsight`](https://github.com/vectorize-io/hindsight) (`artagon/aitools/hindsight` `1.3.x`): loopback-only semantic agent memory (`127.0.0.1:8888`), `hindsight` CLI workflows, and harness-scoped `hindsight-mcp` stdio tools.

## Installation

```bash
brew install artagon/aitools/hindsight
apm install artagon/homebrew-aitools/plugins/artagon-hindsight
```

Installing or loading this plugin registers no hooks, no MCP servers, and no background processes. The `artagon/aitools/hindsight` build restricts Hindsight to loopback HTTP (`127.0.0.1`, `::1`, `localhost`) and local stdio JSON-RPC, disabling Cloud endpoints, `autoUpdate`, and `hindsight-coding-agents update` (`exit 2`).

## Skill Roster

| Skill | Scope |
| --- | --- |
| [`hindsight`](skills/hindsight/SKILL.md) | Loopback `hindsight` CLI, fail-closed `HINDSIGHT_MCP_HARNESS=<harness> hindsight-mcp`, opt-in `hindsight-coding-agents`, and all 8 `hindsight_*` MCP tools |
