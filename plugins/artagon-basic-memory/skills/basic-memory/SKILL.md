---
name: basic-memory
description: "Manages local Markdown knowledge graphs with basic-memory (bm) 1.0.x CLI and stdio MCP tools. Use when reading, searching, writing, or linking local Basic Memory notes, projects, Observations, or Relations. Do not use for Basic Memory Cloud, remote SSE/HTTP transports, or transient session scratch."
license: MIT
---

# `basic-memory` (`bm`) Local Knowledge Graph & Stdio MCP (`basic-memory`)

Skill marker: `artagon-basic-memory/basic-memory/v1`.

Search, author, link, and validate local Markdown knowledge-graph notes using `artagon/aitools/basic-memory` (`basic-memory` and `bm` `1.0.x`).

## 1. Tap Hardening & Local-Stdio-Only Boundary (`Formula/basic-memory.rb`)

Install or upgrade via Homebrew:

```bash
brew install artagon/aitools/basic-memory
brew upgrade artagon/aitools/basic-memory
```

The `artagon/aitools/basic-memory` wrapper enforces strict local-only execution on both `basic-memory` and `bm`:
- **Blocked commands & flags (`exit 2`)**: `basic-memory cloud ...`, `--cloud`, `--transport sse`, `--transport=streamable-http` (only `--transport stdio` is permitted), and `basic-memory update` / `bm update`.
- **Enforced environment defaults**: `BASIC_MEMORY_FORCE_LOCAL=true`, `BASIC_MEMORY_EXPLICIT_ROUTING=true`, `BASIC_MEMORY_AUTO_UPDATE=false`, `BASIC_MEMORY_NO_PROMOS=1`, `BASIC_MEMORY_CLOUD_PROMO_OPT_OUT=true`, `BASIC_MEMORY_LOGFIRE_ENABLED=false`, and `BASIC_MEMORY_LOGFIRE_SEND_TO_LOGFIRE=false`.
- Positional arguments containing words like `cloud` or `update` on local subcommands (for example `bm grep cloud` or `bm tool search cloud`) pass through normally.

## 2. `bm` CLI Workflows (`1.0.x`)

Use `--project <project>` to target a specific Basic Memory project explicitly:

```bash
# Health, project registry, and index maintenance:
bm status --project main
bm doctor
bm project list
bm reindex --project main
bm prune --project main

# Navigate and search notes from the shell:
bm ls --project main /
bm tree --project main
bm find --project main --name "*.md"
bm grep --project main "token rotation"
bm grep --semantic --project main "authentication architecture"
bm cat --project main specs/auth-flow
bm head --project main specs/auth-flow
bm orphans --project main

# Invoke any bm_* MCP tool directly from the CLI:
bm tool search --project main "rate limiter"
bm tool context --project main "memory://specs/auth-flow"
bm schema validate --project main
```

## 3. Stdio MCP Registration & `bm_*` Tool Contract

Register the local stdio MCP server only after showing the command and obtaining user approval:

```bash
BM_BIN="$(brew --prefix artagon/aitools/basic-memory)/bin/basic-memory"
claude mcp add basic-memory -s user -- "${BM_BIN}" mcp
codex mcp add basic-memory -- "${BM_BIN}" mcp
```

Because `BASIC_MEMORY_EXPLICIT_ROUTING=true` is set by the tap wrapper, **always pass `project="<project_name>"` explicitly** on `bm_*` MCP calls (discover active projects first via `bm_project`):

| MCP Tool | Purpose & Safety Rules |
| --- | --- |
| `bm_project` | List configured projects, inspect recent activity, or create a local project (confirm before creating) |
| `bm_search` | Keyword or semantic search across notes (`project`, `query`) |
| `bm_find` | Recursively locate files by glob or notes by frontmatter attributes (`project`) |
| `bm_list` | List immediate contents of a folder (`project`, `path`) |
| `bm_read` | Read a note or slice by lines, section, or token budget; returns checksum metadata (`project`, `identifier`) |
| `bm_context` | Traverse `memory://...` outgoing and incoming `Relations` to assemble connected graph context (`project`) |
| `bm_write` | Create a new Markdown note (or replace only when overwrite is explicitly intended; `project`, `title`, `folder`, `content`) |
| `bm_edit` | Apply targeted edits (`append`, `prepend`, `find_replace`, `replace_section`); read first and pass `expected_checksum` when supported to prevent lost updates |
| `bm_move` | Move or rename a note/folder while updating graph permalinks (`project`) |
| `bm_delete` | Delete a note or folder (`recursive: true` for non-empty folders); **destructive — require explicit user approval** |
| `bm_schema` | Validate notes against frontmatter schemas, infer schemas, or inspect schema drift (`project`) |

## 4. Structured Markdown Note Format

Write self-contained Markdown notes with YAML frontmatter, categorized `Observations`, and typed `Relations` so `basic-memory` indexes semantic edges cleanly:

```markdown
---
title: Auth Token Rotation
type: spec
permalink: specs/auth-token-rotation
tags:
  - security
  - auth
---

# Auth Token Rotation

## Observations
- [decision] Refresh tokens rotate on every exchange with 30-second reuse detection #security
- [constraint] Access token TTL is capped at 15 minutes across all API gateways #auth

## Relations
- implements [[Security Baseline]]
- relates_to [[API Gateway Routing]]
```

Never store raw secrets, API keys, tokens, credentials, or PII in Basic Memory notes.

## Harmless invocation

Example: `basic-memory check installed version, local projects, and index status without modifying any files`.

Run `bm --version`, `bm project list`, and `bm status` (using isolated `BASIC_MEMORY_CONFIG_DIR` / `BASIC_MEMORY_HOME` if uninitialized), and report `mutations=none`.

## Output contract

Return the detected `bm` version, target `project` name, exact `bm` CLI or `bm_*` MCP calls executed or proposed, affected note permalinks, and skill marker `artagon-basic-memory/basic-memory/v1`.
