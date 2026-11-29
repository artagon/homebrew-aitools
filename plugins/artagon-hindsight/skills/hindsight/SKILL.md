---
name: hindsight
description: "Queries, reflects on, and configures local semantic agent memory with hindsight 1.3.x CLI and hindsight-mcp. Use when searching Hindsight pages, running hindsight_reflect, managing local memory banks on 127.0.0.1:8888, or registering hindsight-mcp. Do not use for Hindsight Cloud or remote endpoints."
license: MIT
---

# `hindsight` Loopback Semantic Memory & Harness-Scoped MCP (`hindsight`)

Skill marker: `artagon-hindsight/hindsight/v1`.

Query repository memory pages, run deep causal reflection over past decisions, manage local memory banks, and configure harness-scoped stdio MCP using `artagon/aitools/hindsight` (`1.3.x`).

## 1. Three-Binary Architecture & Loopback Boundary (`Formula/hindsight.rb`)

Install or upgrade via Homebrew:

```bash
brew install artagon/aitools/hindsight
brew upgrade artagon/aitools/hindsight
```

`artagon/aitools/hindsight` installs three hardened entrypoints:

| Binary | Role & Hardening Contract |
| --- | --- |
| `hindsight` | Rust CLI targeting `http://127.0.0.1:8888` by default (`HINDSIGHT_API_URL`, `-p` / `HINDSIGHT_PROFILE`, `-o pretty\|json\|yaml`). Rejects any non-loopback URL (`exit 1`; only `127.0.0.1`, `::1`, and `localhost` are permitted). |
| `hindsight-mcp` | Stdio JSON-RPC MCP server. **Fails closed (`exit 2`) if `HINDSIGHT_MCP_HARNESS` is unset**, preventing sessions from writing to or reading from the wrong agent harness bank. Rejects non-loopback `apiUrl` (`exit 1`). |
| `hindsight-coding-agents` | Opt-in host integration installer (`self-hosted` on loopback or `daemon` mode only; `autoUpdate` patched to `false`). Blocks `--server cloud` and `hindsight-coding-agents update` (`exit 2`), and rejects non-loopback `--api-url` (`exit 1`). |

Never run `npx @vectorize-io/hindsight-coding-agents update` or `hindsight-coding-agents update`; Homebrew owns upgrades.

## 2. Harness-Scoped `hindsight-mcp` Registration

Always set `HINDSIGHT_MCP_HARNESS` to the exact invoking client identifier (`claude-code`, `codex`, `cursor-cli`, `antigravity-cli`, `gemini-cli`, `opencode`) so bank resolution and `harness:<id>` stamps stay isolated. Show the command and obtain user approval before modifying client config:

```bash
HINDSIGHT_MCP_BIN="$(brew --prefix artagon/aitools/hindsight)/bin/hindsight-mcp"

# Claude Code:
claude mcp add hindsight -s user \
  -e HINDSIGHT_MCP_HARNESS=claude-code \
  -e HINDSIGHT_API_URL=http://127.0.0.1:8888 \
  -- "${HINDSIGHT_MCP_BIN}"

# OpenAI Codex:
codex mcp add hindsight \
  --env HINDSIGHT_MCP_HARNESS=codex \
  --env HINDSIGHT_API_URL=http://127.0.0.1:8888 \
  -- "${HINDSIGHT_MCP_BIN}"
```

- When a host spawns stdio MCP servers outside the project directory, pass `HINDSIGHT_MCP_PROJECT_CWD="<abs_repo_path>"` (or pass `${workspaceFolder}` as positional argument 1 when `HINDSIGHT_MCP_HARNESS=cursor-cli`).
- Opt-in full host integration (`hindsight-coding-agents install <harness> --server self-hosted --api-url http://127.0.0.1:8888` or `--server daemon`) modifies live agent configuration (`~/.hindsight/coding-agent.json` and client hooks/MCP); always obtain explicit user approval first.

## 3. All 8 `hindsight_*` Stdio MCP Tools (`1.3.x`)

| MCP Tool | Mode | Parameters & Usage |
| --- | --- | --- |
| `hindsight_sync_status` | Read-only | *(none)* — Check whether git history seeding, conversation ingestion, and page synthesis are synced |
| `hindsight_diagnose` | Read-only | *(none)* — Inspect resolved `bank_id`, `harness`, `workspace`, `api_url`, and non-secret env flags |
| `hindsight_list_pages` | Read-only | *(none)* — List synthesized repository pages (`id`, `title`, `description`) at task start |
| `hindsight_search_pages` | Read-only | `query` (string) — Hybrid BM25 + semantic search over repository pages; follow up with `hindsight_read_page` |
| `hindsight_read_page` | Read-only | `page_id` (string) — Read full Markdown content of a page (and follow `[[page:<id>]]` links) |
| `hindsight_reflect` | Read-only | `query` (string) — Multi-step agentic synthesis over git decisions, sessions, and documents for root-cause "why" questions |
| `hindsight_capture_initiative` | Write | `title`, `summary`, optional `relates_to_page_id` — Record a newly approved feature/initiative (or update an existing page when scope changes; skip for small bug fixes/chores) |
| `hindsight_ingest_document` | Write | `title`, `content` — Store durable design notes or supersede stale memories via `"Correction: <topic>"` (never store secrets or PII) |

**Verification & crediting rule**: Past memories can lag behind recent code edits. Always verify retrieved claims against current repository source before acting on them, and credit material Hindsight findings in responses (`> **From Hindsight memory (<page>)** — <verified summary>`).

## 4. `hindsight` CLI Quick Reference (`127.0.0.1:8888`)

```bash
# Check local server reachability and version:
hindsight --version
hindsight health
hindsight -o json bank list

# Inspect and query a repository memory bank from the shell:
hindsight -o json pages list <bank_id>
hindsight memory recall <bank_id> "why did we pin tree-sitter-java?"
hindsight memory reflect <bank_id> "what invariants govern bottle signing?"
hindsight document list <bank_id>
hindsight operation list <bank_id>
```

Additional CLI groups: `entity`, `tag`, `chunk`, `mental-model`, `kb` (raw knowledge banks), `directive`, `webhook`, `audit`, `fs` (mirror pages to local Markdown), `explore` (interactive TUI — do not run headless), `ui`, `profile`, and `configure --api-url http://127.0.0.1:8888`.

## Harmless invocation

Example: `hindsight check installed CLI version, harness guard, and local server health without modifying any files`.

Run `hindsight --version` and `HINDSIGHT_API_URL=http://127.0.0.1:8888 hindsight health` (reporting unreachable daemon cleanly if no local server is running), and report `mutations=none`.

## Output contract

Return the detected `hindsight` version, loopback `api_url` (`http://127.0.0.1:8888`), `HINDSIGHT_MCP_HARNESS` setting, exact `hindsight` CLI or `hindsight_*` MCP calls executed or proposed, source verification status, and skill marker `artagon-hindsight/hindsight/v1`.
