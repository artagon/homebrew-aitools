# Per-Harness Installation, MCP Configuration & Verification (`artagon-lean`)

`artagon-lean` ships four skills (`lean-setup`, `lean-prove`, `lake-project`,
`lean-audit`), deterministic Bash 3.2 scripts (`lean-doctor.sh`, `lean-audit.sh`),
and one strictly read-only auditor subagent (`lean-auditor`) with **zero**
bundled hooks and **zero** automatic config writes.

## 1. Install

### Prerequisite: `elan` and Hardened Local MCP Servers

```bash
brew install elan-init
brew tap artagon/aitools
brew trust --formula artagon/aitools/lean-lsp-mcp artagon/aitools/lean-probe
HOMEBREW_VERIFY_ATTESTATIONS=1 brew install artagon/aitools/lean-lsp-mcp artagon/aitools/lean-probe
```

Or enter the Nix development shell from `artagon/formal-nix`:

```bash
nix develop github:artagon/formal-nix#lean
```

### OpenAPM Plugin Installation (`apm`)

```bash
apm install artagon/homebrew-aitools/plugins/artagon-lean --target <claude|codex|copilot|cursor|gemini|opencode|antigravity>
```

### Read-Only Agent (`agents/lean-auditor.md`)

- `agents/lean-auditor.md` omits a `model` frontmatter override so OpenAPM's
  Codex compiler leaves the model unset in `.codex/agents/lean-auditor.toml`
  and Codex inherits the active session model automatically.
- **Codex `sandbox_mode` note:** OpenAPM's generic Markdown-to-TOML agent
  compiler does not automatically inject `sandbox_mode = "read-only"` into
  `.codex/agents/*.toml`. Operators seeking OS-level read-only enforcement in
  Codex should add `sandbox_mode = "read-only"` to
  `.codex/agents/lean-auditor.toml` or run Codex in read-only sandbox mode.

## 2. Five-Surface MCP Configuration

Configure `lean-lsp-mcp` and/or `lean-probe` (`lean-probe mcp`) as local
`stdio` servers with explicit user approval:

| Surface | Config Path | Transport & Key Rules | Trust / Approval Requirement |
| :--- | :--- | :--- | :--- |
| **Claude Code** | Project `.mcp.json` or `~/.claude.json` (`mcpServers`) | Local `stdio` (`command`, `args`, `env`) | Approve project MCP server on prompt |
| **OpenAI Codex** | Project `.codex/config.toml` or `~/.codex/config.toml` (`[mcp_servers.<name>]`) | Local `stdio` (`command`, `args`, `env`, `enabled_tools`) | Trust project directory in Codex |
| **Antigravity (`agy`)** | Project `.agents/mcp_config.json` or `~/.gemini/config/mcp_config.json` (`mcpServers`) | Local `stdio` (`command`, `args`, `env`); if HTTP transport is ever configured, use **`"serverUrl"`** (Antigravity rejects `url` and `httpUrl`) | Trust exact workspace folder; linked Git worktrees require separate approval |
| **GitHub Copilot CLI** | Project `.mcp.json` / `.github/mcp.json` or `~/.copilot/mcp-config.json` (`mcpServers`) | Local `stdio` (`type: "stdio"`, `command`, `args`, `tools`) | Trust workspace folder |
| **GitHub Copilot cloud agent** | Repository Settings -> Copilot -> MCP servers | **`NOT_SUPPORTED`** for host-local `stdio` or loopback verification servers | Cloud sandbox cannot reach host `lean`/`lake` or local stdio MCP processes |

### Example `stdio` Stanzas

**Claude Code (`.mcp.json`) / Antigravity (`.agents/mcp_config.json`):**

```json
{
  "mcpServers": {
    "lean-lsp-mcp": {
      "command": "lean-lsp-mcp",
      "args": [],
      "env": {
        "ELAN_GITHUB_TOKEN_SOURCE": "none",
        "LEAN_LOOGLE_LOCAL_ONLY": "true"
      }
    },
    "lean-probe": {
      "command": "lean-probe",
      "args": ["mcp"],
      "env": {
        "ELAN_GITHUB_TOKEN_SOURCE": "none",
        "LEAN_PROBE_AUTO_BUILD": "0",
        "LEAN_PROBE_ALLOW_REPL_DOWNLOAD": "0"
      }
    }
  }
}
```

**OpenAI Codex (`.codex/config.toml`):**

```toml
[mcp_servers.lean-lsp-mcp]
command = "lean-lsp-mcp"
args = []
enabled_tools = [
  "lean_goal",
  "lean_term_goal",
  "lean_diagnostic_messages",
  "lean_hover_info",
  "lean_completions",
  "lean_file_outline",
  "lean_local_search",
  "lean_multi_attempt",
  "lean_verify",
  "lean_profile_proof",
  "lean_build"
]

[mcp_servers.lean-lsp-mcp.env]
ELAN_GITHUB_TOKEN_SOURCE = "none"
LEAN_LOOGLE_LOCAL_ONLY = "true"

[mcp_servers.lean-probe]
command = "lean-probe"
args = ["mcp"]
enabled_tools = [
  "lean_status",
  "lean_check",
  "lean_check_target",
  "lean_proof_state",
  "lean_tactic",
  "lean_close_proof"
]

[mcp_servers.lean-probe.env]
ELAN_GITHUB_TOKEN_SOURCE = "none"
LEAN_PROBE_AUTO_BUILD = "0"
LEAN_PROBE_ALLOW_REPL_DOWNLOAD = "0"
```

**GitHub Copilot CLI (`.github/mcp.json`):**

```json
{
  "mcpServers": {
    "lean-lsp-mcp": {
      "type": "stdio",
      "command": "lean-lsp-mcp",
      "args": [],
      "tools": [
        "lean_goal",
        "lean_term_goal",
        "lean_diagnostic_messages",
        "lean_hover_info",
        "lean_local_search",
        "lean_multi_attempt",
        "lean_verify"
      ]
    },
    "lean-probe": {
      "type": "stdio",
      "command": "lean-probe",
      "args": ["mcp"],
      "tools": [
        "lean_status",
        "lean_check",
        "lean_check_target",
        "lean_proof_state",
        "lean_tactic",
        "lean_close_proof"
      ]
    }
  }
}
```

## 3. Verify

1. Confirm `lean-setup`, `lean-prove`, `lake-project`, and `lean-audit` appear in `/skills`.
2. Run `skills/lean-setup/scripts/lean-doctor.sh --json` and verify exit `0` and `"mutations": "none"`.
3. Confirm `/mcp` lists `lean-lsp-mcp` / `lean-probe` connected, and run a read-only `lean_status` or `lean_local_search` call.

## 4. Limits

| Surface / Capability | Status | Reason |
| :--- | :--- | :--- |
| **GitHub Copilot cloud agent** | `NOT_SUPPORTED` | Cloud sandbox cannot execute host `elan`/`lean`/`lake` or local stdio MCP servers |
| **Remote premise search in `lean-lsp-mcp`** | Disabled by default | `artagon/aitools/lean-lsp-mcp` disables all 4 outbound search tools unless `HOMEBREW_LEAN_LSP_MCP_REMOTE_SEARCH=1` |
| **Auto REPL download in `lean-probe`** | Disabled by default | `artagon/aitools/lean-probe` sets `LEAN_PROBE_ALLOW_REPL_DOWNLOAD=0`; stage `.lake/packages/repl` or opt in explicitly |

## 5. Security

- **Tools that write:** None in `lean-doctor.sh`, `lean-audit.sh`, `lean-auditor`, or `lean-probe`. `lean_build` compiles `.lake/build/` artifacts only when invoked explicitly during authoring.
- **Data that leaves the machine:** Zero by default under Artagon's hardened wrappers (`ELAN_GITHUB_TOKEN_SOURCE=none`, remote search disabled, `DO_NOT_TRACK=1`).
- **Secrets:** Zero API keys or GitHub tokens required for local proving.
