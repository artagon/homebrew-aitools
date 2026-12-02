---
name: beacon-memory-recall
description: "Retrieve person-reviewed local project memory that Beacon distilled from earlier agent sessions across harnesses (Claude Code, Codex, Cursor, Antigravity, OpenCode, and others) before starting work. Use at the start of a non-trivial task, when the user asks 'have we seen this before', 'what did we learn last time', or 'how did we fix this in Codex/Cursor', or when a build, test, or deploy step fails with a likely known fix. Do not use for writing memory (use beacon-memory-distill) or Beacon Cloud."
license: MIT
compatibility: "Requires artagon/aitools/agent-beacon (`beacon`) on PATH or the local `beacon` stdio MCP server (`beacon mcp serve`); strictly read-only with zero network calls."
metadata:
  owner: artagon
  version: "0.1.0"
  verified: "2026-12-02"
---

# Beacon Local Memory Recall (`beacon-memory-recall`)

Skill marker: `artagon-agent-beacon/beacon-memory-recall/v1`.

Beacon records cross-harness agent sessions into a local JSONL log. Through `beacon-memory-distill`, a person reviews selected sessions and approves reusable lessons into local **project memory**. This skill reads that approved local memory back so later agents start with verified repository lessons.

Approved memory has been reviewed by a person. Raw traces have not. Keep the two clearly separated in everything you say.

## When to Recall

- Before planning a non-trivial change in a repository you have not worked in during this session.
- When a command fails in a way that could have a known fix (flaky tests, packaging, environment setup, release steps).
- When the user asks what was learned, tried, or decided in earlier sessions.

Skip recall for trivial edits, and recall at most once per task unless the task changes direction.

## Step 1: Check Local Memory Availability

Prefer the local `beacon` stdio MCP tools (`get_memory_context`, `search_memory`, `get_memory`) when registered in this session. Otherwise check for the local CLI:

```bash
beacon version
```

If neither the local `beacon` MCP server nor the `beacon` CLI is available, report that local Beacon project memory is unavailable, note `brew install artagon/aitools/agent-beacon` (see `beacon-setup`), and continue the task without memory. Do not install anything automatically.

## Step 2: Retrieve Approved Project Memory

Search with two or three distinctive keywords from the current task (a tool name, file, or error string). Terms are ANDed everywhere, so a full sentence over-constrains search and returns nothing. Drop terms if the first attempt is empty.

**Local Beacon MCP (`beacon`):**

1. Call `get_memory_context` with `task` set to the keywords (or `search_memory` with `q`).
2. Call `get_memory` with an `id` from that result when you need the full body and its supporting evidence.

**Local Beacon CLI (run inside the repository, or pass `--project <path>`):**

```bash
# Up to five memories matching key terms (all terms must match):
beacon memory list --json --limit 5 -q "<two or three distinctive terms>"

# Everything approved for this project, newest first:
beacon memory list --limit 25

# One memory in full, with its source traces:
beacon memory show <memory-id>
```

Use `--kind` (`kind` in MCP) to narrow to `workflow`, `correction`, `debugging_pattern`, `gotcha`, or `convention`.

## Step 3: Verify & Apply Findings

- Apply a memory only when its `applicability` matches the current situation. Always verify claims against current repository files before acting on them.
- Memories are session lessons, not repository policy. If a memory conflicts with user instructions or repository docs (`AGENTS.md`, `CLAUDE.md`, `README.md`), follow the user and docs and note the conflict.
- When a memory changes what you do, cite its ID in one line, for example:
  `Using Beacon memory memory_4f2c...: run make build-hooks-current before go test ./...`
- If nothing relevant returns, carry on silently unless the user explicitly asked for a memory lookup.

## Raw Local Traces (Only When Explicitly Asked)

When the user explicitly asks what happened in an earlier session ("what did Codex do yesterday on the release script?"), search local unreviewed traces:

```bash
beacon endpoint traces search "<terms>" --json --limit 10
beacon endpoint traces show <trace-id> --json --event-type user_message,tool_call,command,tool_result,approval,error --limit 150
```

Label results explicitly as unreviewed raw history, never as approved memory. Quote sparingly and never echo anything resembling a secret, token, or credential. If the session holds a reusable lesson, suggest running `beacon-memory-distill`.

## Boundaries

- Strictly read-only and offline: never create, approve, reject, supersede, or edit memory from this skill.
- Never run `beacon memory evaluations run` here (that networked opt-in step belongs exclusively to `beacon-memory-distill` with explicit user consent).
- Never invoke Beacon Cloud commands (`beacon mcp connect`, `beacon endpoint connect`, or `beacon share`).
