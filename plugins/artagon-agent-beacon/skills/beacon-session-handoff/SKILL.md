---
name: beacon-session-handoff
description: "Continue a selected local agent session in another supported coding-agent harness (Claude Code, Codex, Copilot CLI, Cursor, OpenCode, and others) using Beacon's detached CLI launcher. Use when the user asks to hand off, transfer, continue, or reopen local work in another runtime. Do not use to bypass destination runtime approval prompts or run interactive destination agents inside a non-TTY tool shell."
license: MIT
compatibility: "Requires artagon/aitools/agent-beacon (`beacon`) on PATH with local session history; strictly local with zero network calls."
metadata:
  owner: artagon
  version: "0.1.0"
  verified: "2026-12-02"
---

# Beacon Local Session Handoff (`beacon-session-handoff`)

Skill marker: `artagon-agent-beacon/beacon-session-handoff/v1`.

Transfer local session context across harnesses without copying conversation text onto a command line. Beacon passes a local handoff brief by file path and launches the destination runtime independently in a new terminal or detached `tmux` session.

## Step 1: Verify Local Beacon CLI

```bash
beacon version
```

If `beacon` is missing, point the user to `brew install artagon/aitools/agent-beacon` (see `beacon-setup`) and stop. Do not install it yourself.

## Step 2: Identify Session & Destination Runtime

1. If the user did not supply a session ID, list local sessions for the current working directory:
   ```bash
   beacon handoff list --here
   ```
   Keep the current-directory scope unless the user asks to search elsewhere. If more than one plausible session matches, ask the user which session ID to continue.
2. Confirm the destination runtime from the user's request (`claude`, `codex`, `copilot`, `cursor`, `opencode`, etc.). Never invent a destination runtime.

## Step 3: Launch Detached (or Print Plan)

Once both the session ID and destination runtime are unambiguous:

```bash
beacon handoff resume <session-id> --agent <runtime> --launch auto --yes
```

- `--launch auto` opens a new terminal window on desktop macOS/Linux (or a workspace tab in `cmux`), and creates a detached `tmux` session with a printable attach command over SSH or headless Linux.
- If automatic launch cannot find a safe terminal surface, report the error and inspect the exact command without launching:
  ```bash
  beacon handoff resume <session-id> --agent <runtime> --print
  ```

Report the returned terminal launcher or `tmux` attach command accurately; never claim success if `beacon handoff resume` returns a non-zero exit code.

## Boundaries

- Never run the destination coding agent interactively inside the current harness's non-TTY shell tool.
- Never pass flags or environment variables that disable or weaken the destination runtime's approval prompts.
- Keep handoff strictly local; never upload or share traces from this skill.
