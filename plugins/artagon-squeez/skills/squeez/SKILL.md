---
name: squeez
description: "Compresses noisy CLI output, expands stashed outputs via squeez mcp, and tests custom filters with squeez 1.50.x. Use when running squeez wrap or filter, retrieving squeez_retrieve keys, or configuring artagon/aitools/squeez alongside rtk. Do not use to wrap rtk commands or rewrite instruction files unprompted."
license: MIT
---

# `squeez` Output Compression & Stash Retrieval (`squeez`)

Skill marker: `artagon-squeez/squeez/v1`.

Compress high-volume CLI output on demand, retrieve full stashed outputs via `squeez mcp`, author custom `.squeez/filters.ini` rules, and preserve clean boundaries with `rtk`. Read [the MCP tools and custom filters reference](references/mcp-and-filters.md) for all 18 stdio MCP tools and `.squeez/filters.ini` syntax.

## 1. Binary Preflight & Tap Conservative Defaults

Check `squeez --version` before running commands. Install or upgrade through Homebrew:

```bash
brew install artagon/aitools/squeez
brew upgrade artagon/aitools/squeez
```

- **Blocked self-updater**: `squeez update` exits `2` by design; Homebrew owns upgrades.
- **Patched tap defaults (`Formula/squeez.rb`)**: Both unconfigured runs and `squeez setup` default to:
  - `auto_compress_md = false`
  - `persona = off`
  - `wrap_bash = false`
- **Configuration**: Stored in `~/.claude/squeez/config.ini` (or `${SQUEEZ_DIR}/config.ini`). Inspect or adjust settings via `squeez config <get|set|list|reset|path>`.

## 2. RTK Coexistence Contract

1. **Keep `wrap_bash = false` whenever `rtk` is active.** Do not install automatic Bash wrapping hooks onto a shell lane already managed by `rtk`.
2. **Never nest `squeez` and `rtk`** (`squeez wrap rtk ...`, `rtk squeez ...`, or `rtk proxy squeez wrap ...`). Double-wrapping corrupts stderr/exit codes, breaks `rtk proxy` unfiltered JSON/byte streams, and interferes with risky-command approval prompts.
3. **Explicit user opt-in**: If the user explicitly enables `wrap_bash = true`, keep `rtk` in the `bypass` list (`bypass = rtk, docker exec, psql, mysql, ssh` in `config.ini`), and prefix literal unfiltered commands with `--no-squeez`.

## 3. On-Demand CLI Workflows (`1.50.x`)

Use `squeez` selectively for tools not already filtered by `rtk`, or when stashing full output behind a 16-hex retrieval key is desired:

```bash
# Check whether squeez considers a command safe and wrappable (exit 0 = yes, exit 1 = bypassed/risky/off):
squeez should-wrap "terraform plan -no-color"

# Execute and compress a noisy non-rtk command, storing full output in the local stash:
squeez wrap terraform plan -no-color

# Pipe existing command output through a named handler hint without wrapping execution:
kubectl describe pod api-0 | squeez filter kubectl

# Preview Markdown token compression on documentation (ALWAYS --dry-run first):
squeez compress-md --dry-run docs/guide.md
```

- Stashed runs append `[squeez: full N-line output stored — call squeez_retrieve with key="<16-hex>" to expand]`; expand slices on demand with `squeez_retrieve` (`key`, optional `start_line`, `count`) or search stashed outputs with `squeez_stash_search`.
- Never run `squeez compress-md` without `--dry-run` on `AGENTS.md`, `CLAUDE.md`, or user-authored Markdown unless the user explicitly approves in-place edits (`--ultra` applies aggressive compression).

## 4. Diagnostics, Rule Discovery & Opt-In Setup

| Task | Command | Mutates host? |
| --- | --- | --- |
| Health and config check | `squeez doctor` | No |
| Token savings summary | `squeez receipt` | No |
| Replay transcripts offline | `squeez gateway-sim [--days 7] [transcript.jsonl...]` | No |
| Find unwrapped high-token commands | `squeez discover` | No |
| Suggest a filter rule from sample output | `<cmd> \| squeez discover --suggest "<cmd>" -` | No (`--apply` writes) |
| Test `.squeez/filters.ini` rules | `squeez filter-test` | No |
| Manage installed filter packs | `squeez filters list` (`add` / `remove` require approval) | `list`: No |
| Benchmark handlers / prune stash | `squeez benchmark [--json]` / `squeez prune` | `prune`: local stash |
| Print agent protocol | `squeez protocol` / `squeez calibrate` | `protocol`: No |
| Opt-in host hook/MCP setup | `squeez setup --host=<claude-code\|codex\|copilot\|gemini\|hermes\|opencode\|pi>` | **Yes (get approval)** |

Register the standalone read-only stdio MCP server (`$(brew --prefix artagon/aitools/squeez)/bin/squeez mcp`) when stash retrieval tools are needed without enabling shell hooks; exact commands are in [references/mcp-and-filters.md](references/mcp-and-filters.md).

## Harmless invocation

Example: `squeez check active configuration defaults and health without modifying any files`.

Run `squeez --version`, `squeez config list`, and `squeez doctor` (in an isolated `SQUEEZ_DIR` when probing cleanly), and report `mutations=none`.

## Output contract

Return the active `squeez` version, effective `auto_compress_md` / `persona` / `wrap_bash` values, exact read-only or approved CLI/MCP commands, `rtk` coexistence status, and skill marker `artagon-squeez/squeez/v1`.
