# artagon-ast-grep

Portable agent skills for [ast-grep](https://ast-grep.github.io/): structural AST search, declaration outlines, repository lint rules, and Valhalla Java setup.

## Requirements

- `ast-grep` 0.51.1 or newer via `brew install artagon/aitools/ast-grep-valhalla` (builds the Valhalla Java grammar for `value class` and `value record`; conflicts with `homebrew/core/ast-grep`).
- `jq` for the read-only doctor script and JSON stream recipes.
- Optional for MCP: `uv` (`uvx`) for the pinned upstream `ast-grep/ast-grep-mcp` server, or a local `ast-grep-mcp-server` binary with `mcp-proxy`.

## Installation

```bash
brew install artagon/aitools/ast-grep-valhalla
apm install artagon/homebrew-aitools/plugins/artagon-ast-grep
```

Installing or loading this plugin registers no hooks, no MCP servers, and no background processes.

## Skills

| Skill | Use |
| --- | --- |
| [`ast-grep`](skills/ast-grep/SKILL.md) | Structural syntax search, inline YAML rules, previewed rewrites, and MCP tools |
| [`ast-grep-outline`](skills/ast-grep-outline/SKILL.md) | Map file or directory declarations, imports, and exports with line numbers |
| [`ast-grep-rules`](skills/ast-grep-rules/SKILL.md) | Author, test, snapshot, and gate rules under `rules/` and `rule-tests/` |
| [`ast-grep-setup`](skills/ast-grep-setup/SKILL.md) | Install, run the read-only doctor, configure `sgconfig.yml`, and register optional MCP |

## Read-Only Doctor

```bash
/bin/bash plugins/artagon-ast-grep/skills/ast-grep-setup/scripts/ast-grep-doctor.sh .
```

Prints one JSON object (active binary, shadowed copies or Homebrew kegs, `valhalla` vs `stock` Java grammar, `sgconfig.yml` status, and MCP route) and modifies zero files. Exit `69` indicates no working `ast-grep` on `PATH`.

## Upstream Provenance

`ast-grep` and `ast-grep-outline` incorporate adapted MIT skills from <https://github.com/ast-grep/agent-skill> by Herrington Darkholme. Byte-exact upstream snapshots and SHA-256 digests are recorded in [`skills/ast-grep/UPSTREAM.md`](skills/ast-grep/UPSTREAM.md) and [`skills/ast-grep-outline/UPSTREAM.md`](skills/ast-grep-outline/UPSTREAM.md).
