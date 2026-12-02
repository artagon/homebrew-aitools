---
name: beacon-memory-promote
description: "Install an approved local Beacon project memory as a project Agent Skill (.agents/skills/<slug>/SKILL.md) so skill-capable harnesses load recurring workflows automatically without a manual memory lookup. Use when the user asks to 'make this a skill', 'promote', 'install', or 'share in the repo' an approved local Beacon memory. Do not use to approve unreviewed candidates (use beacon-memory-distill) or to write into user-level ~/.agents/skills."
license: MIT
compatibility: "Requires artagon/aitools/agent-beacon (`beacon`) on PATH with approved local project memory; strictly offline and writes files inside the target project only after preview and explicit user confirmation."
metadata:
  owner: artagon
  version: "0.1.0"
  verified: "2026-12-02"
---

# Beacon Local Memory Promote (`beacon-memory-promote`)

Skill marker: `artagon-agent-beacon/beacon-memory-promote/v1`.

Approved memory is recalled on demand. A repository **skill** under `.agents/skills/<slug>/SKILL.md` is loaded automatically by skill-capable harnesses (Codex, Cursor, Gemini CLI, GitHub Copilot, OpenCode, Antigravity, and others; Claude Code reads `.claude/skills`) whenever its description matches the task.

Promote selectively — every installed skill adds context considered on every task.

## What to Promote vs Leave in Memory

Good promotion candidates:
- `workflow` and `convention` memories that apply across many tasks in the repository.
- A `debugging_pattern` for a failure that keeps recurring.

Leave in local Beacon memory (recalled on demand by `beacon-memory-recall`):
- One-off gotchas tied to a single file or isolated incident.
- Anything that belongs in `AGENTS.md`, `CLAUDE.md`, or `CONTRIBUTING.md` (propose editing those docs instead).

## Step 1: Select an Approved Local Memory

```bash
beacon memory list --limit 25
beacon memory show <memory-id> --json
```

If `beacon` is missing, point the user to `brew install artagon/aitools/agent-beacon` and stop. Note the memory's `candidate_id` field — `beacon memory skills` takes the **candidate** ID.

## Step 2: Preview Before Writing

```bash
beacon memory skills preview <candidate-id>
```

Review the generated `SKILL.md` with the user:
- Check `description` (built from title + applicability): it must name a sharp trigger (command, path, or error). If it is vague, improve it via `beacon-memory-distill` (approve a replacement and supersede the old memory) rather than promoting a noisy skill.
- Confirm zero secrets, tokens, internal hostnames, or personal details appear anywhere in the body — the file is meant to live in the repository.

## Step 3: Install Only After Explicit User Approval

```bash
beacon memory skills install <candidate-id>
```

This writes `.agents/skills/<slug>/SKILL.md` in the current project (or `--project <path>`). It refuses to overwrite an existing file; pass `--force` only when the user explicitly requests replacing a previously generated skill, and never overwrite hand-edited files without showing a diff and asking first.

If the user also wants Claude Code to discover the repository skill directly from `.claude/skills`, offer (do not run without approval):

```bash
mkdir -p .claude/skills && ln -s ../../.agents/skills/<slug> .claude/skills/<slug>
```

## Step 4: Hand Off

Report the written path and remind the user:
- The generated frontmatter records `beacon_memory_id` and `beacon_candidate_id` provenance so reviewers can trace it to the approved memory and source session.
- It reaches teammates only when committed; do not `git commit` or `git push` unless requested.
- If the underlying memory is later superseded, re-run `preview` and `install --force` from the replacement candidate.

## Boundaries

- Never install without showing `beacon memory skills preview` and receiving explicit user confirmation.
- Never approve, edit, or supersede memory from this skill (use `beacon-memory-distill`).
- Never write to user-level skill directories (`~/.agents/skills`, `~/.claude/skills`); promoted project memories stay scoped to the repository.
