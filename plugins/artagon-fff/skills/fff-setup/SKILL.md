---
name: fff-setup
description: "Install, check, or configure fff-mcp and its agent CLI registration, databases, memory, and indexing. Use fff-search to find files or run searches."
---

# fff setup

Skill marker: `artagon-fff/fff-setup/v1`.

Read [the setup reference](references/setup.md) for CLI flags, stdio MCP registration commands, and state database paths.

## Steps (each host change requires user approval)

1. Install or upgrade: `brew install artagon/aitools/fff-mcp` (upgrade via `brew upgrade artagon/aitools/fff-mcp`); verify `fff-mcp --version` (`fff-mcp 0.11.0`).
2. Run offline healthcheck:
   `fff-mcp --healthcheck --no-update-check --frecency-db "${DB}" --history-db "${DB}.history" "${ROOT}"`
   prints `All checks passed.` and exits `0`. Point `${DB}` inside an existing temporary or state directory so no new parent directories are created during a read-only check.
3. Register as a stdio MCP server using the client's MCP command (`claude mcp add` or `codex mcp add` in [references/setup.md](references/setup.md)) with `--no-update-check` (also injected automatically by the `artagon/aitools/fff-mcp` wrapper) and `--frecency-db "${XDG_STATE_HOME:-${HOME}/.local/state}/fff/frecency.db"`.
4. Optional memory tuning (affects speed/RSS only; coverage remains complete):
   - `--max-cached-files N` (or `FFF_MAX_CACHED_FILES`) caps in-memory cached files; remaining files use temporary mmaps.
   - `--no-content-indexing` indexes filenames only (`grep` remains complete but slower).

Never pass `--enable-home-scan` or `--enable-root-scan` without explicit user instruction.

## Harmless invocation

Example: `fff-setup check the fff server`.

Run the offline `--healthcheck` command from step 2 using an isolated temporary state directory and report `mutations=none`.

## Output contract

Return the detected `fff-mcp` version, healthcheck output, exact registration commands proposed, and which actions await user approval.
