# Lean 4 MCP Servers & Local-First Hardening Reference

## 1. `lean-lsp-mcp` (`artagon/aitools/lean-lsp-mcp`, `v0.33.0`, MIT)

Local-first stdio MCP server wrapping `lake serve` / `lean --server` (optional
`LEAN_REPL=true` for faster tactic checks).

| Category | Local Tools (Enabled by Default) |
| :--- | :--- |
| Goal & type inspection | `lean_goal`, `lean_term_goal`, `lean_hover_info`, `lean_get_widgets` |
| Diagnostics & outlines | `lean_diagnostic_messages`, `lean_file_outline`, `lean_declaration_file`, `lean_references`, `lean_completions`, `lean_code_actions` |
| Search & verification | `lean_local_search`, `lean_run_code`, `lean_multi_attempt`, `lean_verify`, `lean_profile_proof`, `lean_minimal_hypotheses`, `lean_build` |

**Disabled by default in Artagon's wrapper (outbound network):**
`lean_leansearch`, `lean_leanfinder`, `lean_hammer_premise`, `lean_loogle`.
The wrapper forces `LEAN_LOOGLE_LOCAL_ONLY=true` and unions these 4 tools into
`LEAN_MCP_DISABLED_TOOLS` (and `--disable-tools`) unless the user explicitly
sets `HOMEBREW_LEAN_LSP_MCP_REMOTE_SEARCH=1` or `LEAN_LSP_MCP_REMOTE_SEARCH=1`.
Non-loopback `--host` values are rejected with `exit 2`.

## 2. `lean-probe` (`artagon/aitools/lean-probe`, `v0.4.0`, MIT)

Fully local, read-only warm-REPL CLI and stdio MCP server (`lean-probe mcp`):

| Tool | Purpose |
| :--- | :--- |
| `lean_status` | Reports Lake project root, staged local REPL path, and warm status |
| `lean_check` | Checks a Lean snippet against the warm project environment |
| `lean_check_target` | Checks a candidate proof for a specific declaration |
| `lean_proof_state` | Returns open proof goals at a target position |
| `lean_tactic` | Evaluates a single tactic step in the warm REPL |
| `lean_close_proof` | Tests closing tactics against open goals without writing files |

**Hardened offline defaults:** `LEAN_PROBE_AUTO_BUILD=0`,
`LEAN_PROBE_ALLOW_REPL_DOWNLOAD=0`, `ELAN_GITHUB_TOKEN_SOURCE=none`,
`DO_NOT_TRACK=1`, loopback-only `--host`, and blocked `update`/`upgrade`.
Stage a pre-built local REPL at `.lake/packages/repl` or point
`LEAN_PROBE_LOCAL_REPL_PATH` / `--local-repl-path` to it for offline checks.
