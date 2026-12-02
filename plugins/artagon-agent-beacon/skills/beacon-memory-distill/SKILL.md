---
name: beacon-memory-distill
description: "Distill recorded local Beacon agent traces (Claude Code, Codex, Cursor, Antigravity, OpenCode, and others) into reviewed, reusable project memory. Inspects local traces, drafts grounded lessons with event evidence, obtains explicit user confirmation, and stores approved project memory locally. Use when the user asks to 'learn from', 'remember', 'save the lesson from', or 'turn into memory' a recent session, fix, or debugging effort, or asks to review Beacon memory candidates. Do not use for Beacon Cloud or unapproved writes."
license: MIT
compatibility: "Requires artagon/aitools/agent-beacon (`beacon`) on PATH with local endpoint capture. The primary workflow is 100% local and offline; optional evaluator scoring requires explicit user confirmation and an explicit API key."
metadata:
  owner: artagon
  version: "0.1.0"
  verified: "2026-12-02"
---

# Beacon Local Memory Distill (`beacon-memory-distill`)

Skill marker: `artagon-agent-beacon/beacon-memory-distill/v1`.

Turn selected local Beacon traces into person-reviewed **approved project memory** that any agent in any harness can recall locally:

1. Preflight local CLI and trace history.
2. Pick a small set (1–3) of finished local `session:` traces.
3. Read each filtered source trace and draft a grounded lesson with supporting event numbers.
4. Present every draft and wait for the user to confirm, edit, or reject each one.
5. Record confirmed candidates locally and approve, reject, or supersede per the user's explicit decision.

**You write the lesson from the source trace, and the user approves it.** Never approve placeholder text (`"no lesson text was extracted"`).

Commands that start from a trace (`candidates create`, `evaluations run`) scope memory to the repository the trace recorded. Run every other command from inside the target repository or pass `--project <path>`.

## Step 1: Preflight

```bash
beacon version
beacon endpoint traces status --json
```

- If `beacon` is missing, stop and point the user to `brew install artagon/aitools/agent-beacon` (see `beacon-setup`). Do not install it yourself.
- If `traces status` reports `"enabled": false`, only recent runtime log events are available; offer `beacon endpoint traces reindex` (keeps local 90-day session history on disk) and run it only if the user agrees.

## Step 2: Pick Finished Local Traces

Start with what the user named (a session, date, harness, or topic), or inspect recent local traces and propose up to 3 finished sessions with a concrete correction, fix, or non-obvious workflow:

```bash
beacon endpoint traces list --json --limit 20
beacon endpoint traces list --json --limit 20 -q "<topic terms>"
beacon endpoint traces search "<error text or file>" --json --limit 10
```

Selection rules:
- Only `session:` IDs are sessions. Skip `event:` IDs (single OTLP metric samples such as `claude_code.active_time.total`); raise `--limit` or use `--page` until you see real sessions.
- Skip sessions whose `updated_at` is within the last few minutes (still being written).
- If a session's `repository` is `null`, pass an explicit `--project <path>` justified from the paths in its commands.

## Step 3: Read Filtered Traces & Draft Grounded Lessons

Always filter `traces show` by coarse `--event-type` values (not action names like `prompt.submitted`) so large logs return in seconds instead of timing out:

```bash
beacon endpoint traces show <trace-id> --json \
  --event-type user_message,tool_call,command,tool_result,approval,error \
  --limit 150 > trace-1.json

beacon endpoint traces show <trace-id> --json \
  --event-type user_message,tool_call,command,tool_result,approval,error \
  --offset 151 --limit 150 > trace-2.json

beacon endpoint traces show <trace-id> --json --around-event <n> --before 5 --after 5
```

Reading notes:
- Look for the initial prompt (`user_message`), failed commands or tool errors (`tool_result` failures), user corrections, what finally succeeded, and how verification passed.
- If `user_message.content.included` is `false` (metadata-only retention), do not fabricate a lesson from a hash — report that the trace lacks readable content.
- Clean up any temporary `trace-*.json` scratch files outside the repository (or use a temp dir) and never commit them.

Check for duplicates before drafting:

```bash
beacon memory list --json -q "<two or three distinctive terms>"
beacon memory candidates list --state candidate --json
```

Read [references/lesson-quality.md](references/lesson-quality.md) before drafting your first lesson. Draft title, kind, applicability, body, tags, and exact supporting event numbers. Recommend **reject** if a session holds no reusable lesson, or **supersede** if an existing memory already covers it.

## Step 4: Review Every Draft With the User

Show every draft together with:
- Recommendation (`approve`, `reject`, or `supersede`)
- Target `--project` / repository scope
- Exact trace ID and supporting event numbers

Wait for explicit user confirmation or edits on each item. Silence is not approval.

## Step 5: Record Approved Decisions Locally

For each user-confirmed draft, create the local candidate (body passed via stdin to preserve quoting), then record the user's decision:

```bash
beacon memory candidates create --trace <trace-id> \
  --title "<title>" \
  --kind <workflow|correction|debugging_pattern|gotcha|convention> \
  --applicability "<when this applies>" \
  --tag <tag1> --tag <tag2> \
  --body-file - --json <<'LESSON'
<body>
LESSON
```

Approve, reject, or supersede the resulting `<candidate-id>` (or an existing candidate from `beacon memory candidates list --state candidate --json`):

```bash
beacon memory candidates approve <candidate-id> \
  --reason "Reviewed with the user; lesson drafted from trace events <n>-<m>" \
  --json

beacon memory candidates reject <candidate-id> --reason "<why it is not reusable>"
beacon memory candidates supersede <candidate-id> --replacement <memory-id> --reason "<which memory already covers it>"
```

When approving an existing unedited candidate (for example after an optional evaluator run), pass `--title`, `--kind`, `--applicability`, `--tag`, and `--body-file -` with the user-reviewed lesson text. Verify what was persisted with `beacon memory show <memory-id>`, and note that `beacon-memory-recall` can now retrieve it and `beacon-memory-promote` can optionally promote recurring workflows into `.agents/skills/`.

## Optional: Opt-In Evaluator Pre-Filtering (Networked)

Only when the user explicitly requests automated batch scoring across many traces (up to 10) and allows external or org-hosted evaluation:

1. Run a local dry run first to show trace selection and estimated cost:
   ```bash
   beacon memory evaluations run --dry-run --trace <trace-id>
   beacon memory evaluations run --dry-run --limit 10 --harness <name> --since <rfc3339>
   ```
2. Check whether a key is set without printing its value:
   ```bash
   test -n "${TYPESAFE_API_KEY:-}${BEACON_JEV_API_KEY:-}" && echo "Jev key present" || echo "no Jev key"
   test -n "${SUBQ_API_KEY:-}${BEACON_SUBQ_API_KEY:-}" && echo "SubQ key present" || echo "no SubQ key"
   ```
3. State clearly which endpoint receives the redacted trace projection (`BEACON_JEV_ENDPOINT` / `api.typesafe.ai`, or with `--evaluator subq`, `BEACON_SUBQ_ENDPOINT` / `api.subq.ai`) and the estimated cost, and wait for an explicit yes before running without `--dry-run`. Never ask the user to paste an API key into chat and never pass `--jev-api-key` or `--subq-api-key` on the command line.
4. Inspect promoted candidates (`beacon memory candidates show <candidate-id> --json`) and continue at Step 3–5 above.

## Boundaries

- Keep the workflow strictly local and offline unless the user explicitly opts into Step "Optional: Opt-In Evaluator Pre-Filtering".
- Never file, approve, reject, or supersede any candidate without explicit user confirmation.
- Never put secrets, tokens, credentials, internal hostnames, customer data, or personal details into a title, body, tag, or reason — describe where to obtain them instead.
- Never edit `memory.db` or `runtime.jsonl` directly; always use `beacon` CLI commands.
