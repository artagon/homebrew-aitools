# `artagon-basic-memory`

Portable agent skill for [`basicmachines-co/basic-memory`](https://github.com/basicmachines-co/basic-memory) (`artagon/aitools/basic-memory` `1.0.x`): local-first Markdown knowledge graph authoring, `bm` CLI search/inspection, and local-stdio-only `basic-memory mcp` tool workflows.

## Installation

```bash
brew install artagon/aitools/basic-memory
apm install artagon/homebrew-aitools/plugins/artagon-basic-memory
```

Installing or loading this plugin registers no hooks, no MCP servers, and no background processes. The `artagon/aitools/basic-memory` wrapper enforces local stdio JSON-RPC only, disabling `cloud`, `--cloud`, `sse` / `streamable-http` transports, promos, Logfire telemetry, and in-place self-updates (`exit 2`).

## Skill Roster

| Skill | Scope |
| --- | --- |
| [`basic-memory`](skills/basic-memory/SKILL.md) | Local-stdio-only `basic-memory` / `bm` CLI, explicit-project `bm_*` MCP tools, and structured Markdown `Observations` + `Relations` |
