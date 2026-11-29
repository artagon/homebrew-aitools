---
name: entire-graph-setup
description: "Checks entire-graph readiness (doctor, capabilities, health), warms its committed-tree cache (index), and previews or applies opt-in repository activation (agent-guide, setup). Use when the user asks to check, warm, diagnose, or activate entire-graph. Do not use for code queries (entire-graph-search) or usage reports (entire-graph-stats)."
license: MIT
compatibility: "Requires an installed entire-graph CLI (or entire-cli >= 0.10.0 with graph plugin) and git (>= 2.36) on PATH; setup writes repository instruction files only on explicit user request."
metadata:
  owner: artagon
  version: "0.1.0"
  verified: "2026-11-22"
---

# Entire Graph Setup, Cache, & Health (`entire-graph-setup`)

Skill marker: `artagon-entire-graph/entire-graph-setup/v1`.

Verify `entire-graph` (`entire graph`) installation, language/relation capabilities, indexing health, committed-tree cache warming, and **explicitly authorized** per-repository guide activation. Resolve companion references relative to this physical skill directory:
- [Setup, cache, hooks, and troubleshooting guide](references/setup-and-operations.md)
- [Per-harness consumer installation and verification guide](references/install-harnesses.md)

## 1. Binary Preflight & Flag Authority (Never Auto-Install)

Resolve `EG` once per session: `entire-graph` if `entire-graph version` exits `0`, else `entire graph` if `entire graph version` exits `0` (`entire-cli >= 0.10.0`). If neither exits `0`, report `entire-graph: UNAVAILABLE` as the diagnosis and show — do **not** run — the install command from [the setup reference](references/setup-and-operations.md) unless the user asks. `EG <verb> --help` is authoritative for flags in the installed build.

## 2. Read-Only Diagnostics First (Zero Repository Mutation Default)

Always run diagnostics before proposing any repository or user-settings write:
1. **Binary & no-egress check:** `EG doctor --json` (confirms `provider`, `version`, and `"no_egress": true`).
2. **Language & relation matrix:** `EG capabilities --json` (pass `--json` explicitly; distinguishes `semantic_languages` from `inventory_only_languages`).
3. **Committed-tree parse health:** `EG health --repo . --json` (checks `completeness.health.status`, `flagged_files`, `partial_failures`, and `warnings`; note that `health` builds and caches a missing committed-tree index locally on a cold cache, while `--refresh` also rebuilds and invalidates existing derived cache entries — omit `--refresh` when preserving existing cache entries).
4. **Guide preview without writing files:** `EG agent-guide` prints the exact Markdown `.entire/agent-guide.md` payload to stdout with zero disk writes.

## 3. Cache Prewarming (`index`)

Prewarm the committed-`HEAD` `--profile full` cache before a batch of `--head` queries:

```bash
EG index --repo .
```

- Writes only derivative cache entries under `--cache-dir`, `ENTIRE_PLUGIN_DATA_DIR`, or the OS user cache directory (paths documented in [the setup reference](references/setup-and-operations.md)).
- Do **not** pass `--report PATH` unless the user explicitly asks to write a Markdown report file.

## 4. Explicit-Only Repository Activation (`setup`)

`setup` mutates repository and local Claude settings files — execute it **only** when the user explicitly asks to activate Entire Graph in a repository. Before running `setup`, run `EG agent-guide` and compare its text against the repository's search-lane guidance (`AGENTS.md`, `TOOLS.md`, or equivalent); if the guide's graph-first rule conflicts with existing lane ownership (such as `ripwire`), show the difference and wait for the user's decision.

```bash
EG setup --repo . [--no-claude-hook]
```

Disclose every write and dispatch behavior before running `setup`:
1. `.entire/agent-guide.md` — regenerated **whole** on every run (manual edits do not survive; Entire Brain `setup` also rewrites `.entire/agent-guide.md`, so the last runner wins).
2. `AGENTS.md` — creates or updates one `<!-- entire-agent:begin -->` / `<!-- entire-agent:end -->` managed pointer block preserving user content outside markers.
3. `CLAUDE.md` — writes a managed `entire-agent` inheritance notice when `CLAUDE.md` already imports root `AGENTS.md`, or a direct pointer block otherwise (an in-repo symlink/hardlink shared between `AGENTS.md` and `CLAUDE.md` is updated once).
4. `.claude/settings.local.json` — merges a `SubagentStart` hook (`entire graph hook claude-subagent-start`) unless `--no-claude-hook` is passed. Remind the user to add `/.claude/settings.local.json` to `.gitignore` or `.git/info/exclude` because `setup` never edits ignore files.
5. **Legacy redirects:** Existing legacy Graph/Brain guide files are rewritten as redirects.
6. **Standalone-only installs & non-atomic state:** Both `.entire/agent-guide.md` and the managed blocks hard-code `entire graph <verb>` commands that require `entire-cli >= 0.10.0` plugin dispatch. On standalone-only hosts (`brew install artagon/aitools/entire-graph` without `entire-cli`), those `entire graph` guide commands fail — install `entire-cli >= 0.10.0` and register the binary first, or rely on this plugin's skills without running `setup` (if `setup` is still explicitly requested, pass `--no-claude-hook`). Installation is not atomic across guide and settings files; on partial error, report the written state and rerun.

Never edit `~/.claude/settings.json`, `~/.codex*`, `~/.gemini*`, or Homebrew `pkgshare` files automatically; present opt-in hook snippets from [the setup reference](references/setup-and-operations.md) for user review.

## Harmless invocation

Example: `$entire-graph-setup run read-only doctor, capabilities, and health checks on this repository`.

Resolve `EG`, run `doctor --json`, `capabilities --json`, and `health --repo . --json`, summarize readiness and flagged-file health, and report `mutations=none` for repository and settings files (noting derivative cache entries may be populated if the index was missing).

## Output contract

Return the resolved binary, `doctor --json` / `health --json` summary (`version`, `no_egress`, `status`), exact repository/settings paths written (empty with `mutations=none` unless `setup` or `index --report` was explicitly authorized; note derivative cache writes separately), any `.gitignore` or search-lane conflict follow-up needed, and skill marker `artagon-entire-graph/entire-graph-setup/v1`.
