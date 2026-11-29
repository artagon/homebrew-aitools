---
name: tgrep-setup
description: "Install or check tgrep, build its first repository index, and activate or remove OpenAPM refresh hooks. Use tgrep-troubleshoot for stale indexes, locks, or malfunctioning hooks."
---

# tgrep setup

Skill marker: `artagon-tgrep/tgrep-setup/v1`.

Make `tgrep` ready in one repository, keep its index fresh with OpenAPM hooks
the user chose, and change nothing the user did not ask for. Read
[the setup reference](references/setup.md) for client targets, index lifecycle,
and OpenAPM hook activation.

## Procedure

1. Check the tool: `tgrep --version`. Version 1.2.6 or later is required
   (`brew install artagon/aitools/tgrep`). `tgrep --help` is the authority for
   flags.
2. Find the root with `git rev-parse --show-toplevel` and work from there.
   Refuse `$HOME`, `/`, or any tree outside the approved workspace.
3. Read state without changes: `tgrep status .` and inspect installed APM
   packages (`apm list` when `apm` is available).
4. Build the first index only on request: `tgrep index .`. Confirm that
   `.gitignore` lists `.tgrep/` first. The build writes only `.tgrep/`.
5. Activate refresh hooks per target with explicit user approval via OpenAPM:
   ```bash
   apm install artagon/homebrew-aitools/plugins/artagon-tgrep --target <claude|codex|copilot|cursor|gemini|opencode>
   ```
   Show the target and scope (project vs `-g` user scope) before running.
6. Client rules:
   - `codex`: enable `[features] hooks = true` (or legacy `codex_hooks = true`)
     in `.codex/config.toml` or `~/.codex/config.toml` only after the user
     agrees.
   - `claude` / `copilot`: OpenAPM installs a native plugin in
     `.agents/plugins/artagon-tgrep` with `hooks/hooks.json`. Do not also add
     a manual settings hook, or the hook fires twice.
   - `cursor` / `gemini`: OpenAPM translates `hooks/hooks.json` directly into
     `.cursor/hooks.json` (`Write|Shell`) or `.gemini/settings.json`
     (`BeforeTool`/`AfterTool`).
   - `git`: optional `post-checkout`, `post-merge`, and `post-rewrite` hooks
     can run `tgrep index .` (project scope only, with explicit approval).
7. Verify: run `tgrep status .` and confirm the hook registration for the
   selected target.

## Never

Never weaken permissions, start `tgrep serve` without a request, commit
`.tgrep/`, or edit or remove hooks the user did not ask you to touch.

## Harmless invocation

Example: `tgrep-setup inspect; report readiness and change nothing`.

Run `tgrep --version` and `tgrep status .`. Report `mutations=none`.

## Output contract

Return the `tgrep` version, index state (files, age, server), hook activation
state per target, each change made with its target path, and any remaining
prerequisite or approval needed.
