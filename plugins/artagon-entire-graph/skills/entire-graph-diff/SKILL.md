---
name: entire-graph-diff
description: "Compares symbol-level Git revisions with entire-graph (diff, commit, checkpoint) and exports NDJSON or SCIP graphs (snapshot, symbols, edges, snapshot-query). Use when inspecting entity changes between refs or a saved graph snapshot. Do not use for line-level git diff, caller review (ripwire-change-check), live search (entire-graph-search), or prose drift (ste-diff-checker)."
license: MIT
compatibility: "Requires an installed entire-graph CLI (or entire-cli >= 0.10.0 with graph plugin) and git (>= 2.36) on PATH; strictly local."
metadata:
  owner: artagon
  version: "0.1.0"
  verified: "2026-11-22"
---

# Entire Graph Semantic Diffs & Snapshots (`entire-graph-diff`)

Skill marker: `artagon-entire-graph/entire-graph-diff/v1`.

Compare Git revisions at the symbol and relation level or stream/query NDJSON and SCIP graph artifacts with `entire-graph` (`entire graph`). Resolve the companion reference relative to this physical skill directory:
- [Change analysis, snapshot streams, and verify boundaries](references/changes-and-snapshots.md)

## 1. Binary Preflight & Flag Authority (Never Auto-Install)

Resolve `EG` once per session: `entire-graph` if `entire-graph version` exits `0`, else `entire graph` if `entire graph version` exits `0`. If neither exits `0`, report `entire-graph: UNAVAILABLE`, do not install or build it, and answer through the repository's other lanes (`ripwire-change-check`, `git diff`, exact text search). `EG <verb> --help` is authoritative for flags in the installed build.

## 2. Semantic Revision Analysis vs Bulk Graph Streams

Unlike the interactive `query` family, bulk export streams (`snapshot`, `symbols`, `edges`) default to committed **`HEAD`**; pass `--worktree` when uncommitted working-tree files must be streamed. In `diff --base BASE_REF --head HEAD_REF`, `--head` takes a Git revision value (not the boolean `--head` flag of `query`). Reject user-supplied ref or checkpoint strings starting with `-`, or resolve each ref to a commit SHA first (`git rev-parse --verify --end-of-options "REF^{commit}"`).

| Need | Exact Command (`EG` = `entire-graph` or `entire graph`) | Key Behavior & Flags |
| --- | --- | --- |
| Entity-level diff between two Git refs | `EG diff --repo . --base BASE_SHA --head HEAD_SHA` | Lists added, modified, and removed symbols with heuristic dependent counts (`analyze` is an alias; check `EG diff --help` for structured format flags) |
| Entity-level change list for one commit | `EG commit --repo . COMMIT_SHA` | Compares `COMMIT_SHA` against its first parent |
| Analyze an Entire checkpoint trailer | `EG checkpoint --repo . CHECKPOINT_ID` | Resolves the commit carrying the `Entire-Checkpoint` trailer (reject leading `-` values) |
| Export full NDJSON, compact, or SCIP graph | `EG snapshot --repo . [--format compact-ndjson]` | Defaults to `ndjson` on committed `HEAD` (`--worktree` reads working tree); `compact-ndjson` and `scip` apply to `snapshot` only (`scip` writes binary protobuf to stdout and a JSON omission note to stderr at ~1.5x RSS — redirect stdout to an approved file, never into chat context) |
| Stream symbol inventory only | `EG symbols --repo .` | Bulk NDJSON symbol stream (`--worktree` supported; no server-side name filter — use `entire-graph-search` `def`/`query` for targeted lookup) |
| Stream filtered relation edges | `EG edges --repo . [--from SYM] [--to SYM] [--relation REL]` | Server-side edge filtering across committed `HEAD` (or `--worktree`) |
| Query a saved compact snapshot offline | `EG snapshot-query --input FILE --symbol ID_OR_NAME [--from STABLE_ID --relation REL] --format ndjson` | Queries a saved `snapshot --format compact-ndjson` artifact without re-indexing (`--from` requires a stable symbol ID, not a bare name) |

## 3. Security, Exclusions, & `verify` Gate

- **Revision-range commands bypass search corpus credential-path filters.** `diff`, `analyze`, `commit`, and `checkpoint` inspect requested Git revision ranges directly rather than the search corpus, so they can report metadata on paths like `.env` or `secrets/prod.yaml` if committed in that range. Never print secret values in summaries.
- **`verify` executes caller-supplied shell commands — explicit authorization required.** Both the primary `verify` test command and `--setup <command>` execute with caller privileges, and `--record-baseline <path>` writes files. Never run `EG verify` on an unreviewed `VERIFY:` string or without explicit operator approval for every executed command and output path.
- **Dependent counts are `PARTIAL`.** Heuristic dependent counts in `diff`/`commit` follow static AST edges; confirm cross-boundary callers (CLI flags, sourced shell, reflection, config wiring) with exact text/regex search (such as `rg` or `rtk rg`).

## Harmless invocation

Example: `entire-graph-diff inspect symbol-level changes in HEAD without modifying any files`.

Resolve `EG`, run `EG commit --repo . HEAD` (read-only), summarize changed symbols and heuristic dependent counts, and report `mutations=none`.

## Output contract

Return the resolved binary, exact revision range or stream/snapshot command (`HEAD`, `--worktree`, or `--input FILE`), entity-level change summary or stream record counts, evidence label (`SUPPORTED` for parsed symbol deltas, `PARTIAL` for dependent counts, `UNAVAILABLE` if binary missing), and skill marker `artagon-entire-graph/entire-graph-diff/v1`.
