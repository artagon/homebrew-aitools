# Metrics, Statusline, and Qualification Reference (`entire-graph` v0.6.0)

`EG stats --help` is authoritative for exact flags in the installed build (upstream `docs/operations.md#reports-and-the-status-line`).

## 1. What `stats` Reads & Writes

- **Reads:** Local Claude Code JSONL transcripts under `~/.claude/projects/<repo-path-slug>/**/*.jsonl` (or `--sessions-dir <dir>` / `--transcript <file>` plus `<session>/subagents/*.jsonl`), pruned by file `mtime` before parsing when `--since 7d|30d` is set, plus worktree file sizes gated by held-root no-follow checks.
- **Writes:** Unchanged transcripts are memoized under the cache directory (keyed on file identity plus binary identity) so repeat runs avoid re-parsing large session logs. Pass `--no-cache` to force a full re-parse without using cached memos (`--cache-dir <dir>` relocates memos). Nothing leaves the machine and no transcript command is ever executed.

## 2. Accounting Models & JSON Field Distinctions

- **Observed behavioral & follow-up fields (`SUPPORTED` over top-level calls, `PARTIAL` for nested compound shell):**
  - Classifies the next five calls after each locate result as `re-query`, `read of a named file`, `no follow-up`, `censored`, `error`, or `ineligible` (reconciled to the observed-result denominator; only result rows name located files, never `Coverage:`, `VERIFY:`, or quoted source).
  - Counts command-position `entire graph <verb>` / `entire-graph <verb>` calls against a closed verb allowlist alongside exploration calls (`Read`, `Grep`, `Glob`, and shell `grep`/`find`/`cat`/`head`/`tail`). Commands nested inside `$()` substitutions or subshells are not a complete inventory.
- **`v0.6.0` headline signed modeled balance (`PARTIAL` — model estimate, never billed proof):**
  - Requires `sessions_with_savings_comparison > 0` (each comparable session must contain both locate results and exploration results; if either result type is missing, comparison is `unavailable`, whereas an available `0` reflects cancellation across positive and negative comparable sessions).
  - `modeled_balance_*` assumes **each no-follow-up locate result replaced one average exploration result of its session**, subtracts **all** locate-result bytes, converts `bytes / 4` to estimated tokens, retains modeled losses, and states its credited population. (Separately, in search responses, `stats.context_block_bytes` now includes `file_outline_bytes` when summing costed context blocks.)
- **Legacy `1:1` context model & compatibility fields:**
  - `--verbose` also prints the legacy unvalidated `1:1` per-call context model (`estimated_savings_bytes_unfloored` / `estimated_savings_est_tokens_unfloored`), which keeps negative balances; label it **legacy** when cited alongside `modeled_balance_*`.
  - Legacy floored positive-only fields (`estimated_savings_bytes`, `estimated_savings_est_tokens`, percentage, and `graph_first` fields) remain for compatibility only and must never be cited as evidence of savings.

## 3. Claude Code Statusline Script (`entire-graph-statusline.sh`)

- Renders single-session `stats --transcript <path> --since all --format json` using `estimated_savings_est_tokens_unfloored` and `sessions_with_savings_comparison` as `1:1 model +N tok`, `-N tok`, `0 tok`, or `unavailable` (detail mode `ENTIRE_GRAPH_STATUSLINE_DETAIL=1` adds observed counts and estimated exploration tokens, never a savings percentage or graph-first claim).
- Binary resolution order in `entire-graph-statusline.sh`: `ENTIRE_GRAPH_BIN` -> `${CLAUDE_PLUGIN_ROOT}/entire-graph` -> `~/.local/share/entire/plugins/bin/entire-graph` -> `${GOBIN}/entire-graph` -> `~/go/bin/entire-graph` -> `command -v entire-graph`. Set `ENTIRE_GRAPH_BIN="$(brew --prefix artagon/aitools/entire-graph)/bin/entire-graph"` if an older `~/go/bin/entire-graph` build exists on the machine.
- Fails open silently (prints nothing, exits `0`) on missing binaries, empty transcripts, or parse errors. Never add `statusLine` to `~/.claude/settings.json` without explicit user approval.
