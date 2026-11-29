---
name: entire-graph-stats
description: "Reports entire-graph stats: graph calls versus grep and file-read exploration in local agent transcripts, observed follow-up rates, and the signed modeled token balance. Use when the user asks about entire-graph usage, token savings, or its statusline badge. Do not use for code search (entire-graph-search), Harness Eval traces (harness-eval-trace), or billed cost accounting."
license: MIT
compatibility: "Requires an installed entire-graph CLI (or entire-cli >= 0.10.0 with graph plugin) on PATH; reads local Claude Code JSONL transcripts offline with zero network egress."
metadata:
  owner: artagon
  version: "0.1.0"
  verified: "2026-11-22"
---

# Entire Graph Usage & Token-Balance Stats (`entire-graph-stats`)

Skill marker: `artagon-entire-graph/entire-graph-stats/v1`.

Measure how local coding-agent sessions used `entire-graph` locate verbs versus `Read`/`Grep`/`Glob`/shell exploration, and report observed follow-up rates and the signed modeled token balance honestly without overclaiming billed savings. Resolve the companion reference relative to this physical skill directory:
- [Metrics, statusline, and qualification rules](references/stats-and-statusline.md)

Provenance only: `references/upstream/UPSTREAM-SKILL.md` is pinned from the `v0.6.0` tag (`references/upstream/UPSTREAM.md` and `upstream-manifest.json` record its digest and Git blob), which ships skill text still describing older accounting. Do **not** load `UPSTREAM-SKILL.md` to write a report: follow this file and [the metrics reference](references/stats-and-statusline.md) on floored vs signed balances, headline wording, badge format, and config safety.

## 1. Binary Preflight & `stats` Invocation

Resolve `EG` once per session: `entire-graph` if `entire-graph version` exits `0`, else `entire graph` if `entire graph version` exits `0`. If neither exits `0`, report `entire-graph: UNAVAILABLE`, do not install or build it, and stop. `EG stats --help` is authoritative for flags in the installed build.

```bash
EG stats --repo . --since 30d --verbose --no-cache       # 30d window: follow-ups, per-verb tables, full re-parse
EG stats --repo . --since 7d --format json --no-cache    # structured JSON (--since 7d, 30d, or all)
EG stats --repo . --transcript PATH --format json --no-cache # single session + <session>/subagents/*.jsonl
```

- Bare `EG stats --repo .` prints only a one-line headline and memoizes unchanged transcripts under the cache directory (`--no-cache` forces a full re-parse — check `EG stats --help` for memo-write behavior; `--cache-dir DIR` relocates memos; `--sessions-dir DIR` overrides `~/.claude/projects/<repo-slug>` discovery and is mutually exclusive with `--transcript`).
- Always pass `--verbose` or `--format json` when explaining per-verb counts, follow-up classes, comparison population, and model assumptions.

## 2. Mandatory Qualification Rules When Reporting

1. **Lead with observed follow-up rates and call counts, not modeled tokens.** Report how the next five calls after each locate result classified (`no follow-up`, `read of a named file`, `re-query`, `censored`, `error`, or `ineligible`, reconciled to the observed-result denominator), command-position graph calls versus exploration calls, and `sessions_with_savings_comparison`.
2. **State the `v0.6.0` signed modeled balance and distinguish the legacy model.**
   - Only **locate** verbs (`query`, `neighbors`, `impact`) enter substitution accounting; bulk/meta verbs receive zero credit.
   - `modeled_balance_*` assumes each no-follow-up locate result replaced one average exploration result of its session, subtracts all locate-result bytes, converts `bytes / 4` to estimated tokens, and retains losses (see [the metrics reference](references/stats-and-statusline.md) for field details).
   - `--verbose` and `entire-graph-statusline.sh` also expose `estimated_savings_est_tokens_unfloored` from the older `1:1` context model; label it **legacy**, and never cite floored positive-only compatibility fields as evidence.
3. **Never claim causal or billed token savings.** Transcript-reported session tokens are billed totals (`input + cache + output`), not savings; an absent follow-up does not prove an avoided call; and nested shell substitutions/subshells are classified heuristically without executing transcript commands.
4. **Distinguish `unavailable` from `0 tok`.** Comparison is `unavailable` whenever a session is missing either locate results or exploration results (`sessions_with_savings_comparison == 0`), whereas `0 tok` means comparable sessions existed and canceled out. Mention opt-in `$entire-graph-setup` only as a recommendation, never running `setup` automatically.

## Harmless invocation

Example: `entire-graph-stats report graph usage, follow-up rates, and modeled token balance for this repository over 7d`.

Resolve `EG`, run `EG stats --repo . --since 7d --format json --no-cache`, summarize observed follow-up rates, locate vs explore counts, and signed modeled balance with assumptions, and report `mutations=none`.

## Output contract

Return the resolved binary, window/scope (`--since`, `--transcript`, or `--repo`), observed follow-up breakdown and graph-vs-exploration counts, `sessions_with_savings_comparison`, signed modeled balance (`modeled_balance_*` and, if statusline/verbose is discussed, legacy `estimated_savings_est_tokens_unfloored`) with explicit substitution assumptions and non-billed disclaimer, and skill marker `artagon-entire-graph/entire-graph-stats/v1`.
