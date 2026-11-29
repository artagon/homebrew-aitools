# `squeez mcp` Stdio Tools & Custom Filter Reference (`1.50.x`)

Guide marker: `artagon-squeez/mcp-and-filters-ref/v1`.

Verified against `artagon/aitools/squeez` `1.50.0` (`Formula/squeez.rb` and upstream `src/commands/mcp_server.rs`).

## 1. Registering `squeez mcp` (Stdio JSON-RPC 2.0)

`squeez mcp` speaks newline-delimited JSON-RPC 2.0 over stdio (MCP protocol `2024-11-05`) and exposes 18 read-only retrieval and session-telemetry tools without requiring `squeez setup` or Bash hooks. Obtain user approval before modifying any client MCP configuration:

```bash
SQUEEZ_BIN="$(brew --prefix artagon/aitools/squeez)/bin/squeez"
claude mcp add squeez -s user -- "${SQUEEZ_BIN}" mcp
codex mcp add squeez -- "${SQUEEZ_BIN}" mcp
```

Remove with `claude mcp remove squeez -s user` or `codex mcp remove squeez`.

## 2. All 18 Read-Only `squeez mcp` Tools

| Tool | Parameters | Purpose |
| --- | --- | --- |
| `squeez_retrieve` | `key` (required 16-hex string), `start_line` (optional 1-based int), `count` (optional int) | Expand full or sliced lines from a compressed `squeez wrap` stash entry |
| `squeez_stash_search` | `query` (required string), `n` (optional max hits) | Search across locally stashed command outputs by substring/keyword |
| `squeez_protocol` | *(none)* | Return compact `squeez` usage rules and retrieval conventions |
| `squeez_recent_calls` | `n` (optional int) | List recent compressed tool/command invocations in the active session |
| `squeez_seen_files` | `limit` (optional int) | List files already read or inspected during the session to avoid redundant re-reads |
| `squeez_seen_errors` | `limit` (optional int) | Summarize distinct compiler, test, or CLI errors encountered in the session |
| `squeez_seen_error_details` | `limit` (optional int) | Retrieve full diagnostic context for recorded session errors |
| `squeez_session_summary` | *(none)* | Compact summary of commands, files touched, and token savings in the current session |
| `squeez_prior_summaries` | `n` (optional int) | Summaries of recent prior sessions recorded in the local store |
| `squeez_search_history` | `query` (required string), `limit` (optional int) | Search prior session command and output history |
| `squeez_file_history` | `path` (required string), `limit` (optional int) | Show recent session reads/touches recorded for a specific file path |
| `squeez_session_detail` | `date` (optional `YYYY-MM-DD` string) | Inspect detailed records for a specific local session date |
| `squeez_session_stats` | *(none)* | Input/output token counts and compression ratio for the current session |
| `squeez_context_pressure` | *(none)* | Estimate cumulative context growth and high-volume sources |
| `squeez_session_efficiency` | *(none)* | Report duplicate reads, repeated commands, and wrapper hit rate |
| `squeez_agent_costs` | *(none)* | Local cost/token savings breakdown across agent hosts |
| `squeez_handler_stats` | *(none)* | Per-handler compression ratios across built-in and custom filters |
| `squeez_enterprise_savings` | *(none)* | Aggregate local token-reduction metrics |

## 3. Authoring & Testing `.squeez/filters.ini` Rules

Project-scoped custom filter rules live in `.squeez/filters.ini` (and user packs are managed via `squeez filters <list|add|remove>`):

1. **Generate a candidate rule from real output** (read-only preview unless `--apply` is passed):
   ```bash
   my-build-tool --verbose | squeez discover --suggest "my-build-tool" -
   ```
2. **Validate `.squeez/filters.ini` deterministically**:
   ```bash
   squeez filter-test
   ```
3. **Bypass rules (`config.ini`)**:
   - Interactive, streaming, secret-bearing, or already-filtered commands belong in `bypass`:
     ```ini
     persona = off
     auto_compress_md = false
     wrap_bash = false
     bypass = rtk, docker exec, kubectl exec, psql, mysql, redis-cli, ssh, vim
     ```
   - Prefix any individual command with `--no-squeez` when raw unfiltered output is required.
