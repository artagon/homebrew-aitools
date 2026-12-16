# Per-Harness Installation, MCP Configuration & Verification (`artagon-tlaplus`)

`artagon-tlaplus` ships four skills (`tla-setup`, `tla-model`, `tla-check`,
`tla-proof`), deterministic Bash 3.2 scripts (`tla-doctor.sh`,
`tla-flip-check.sh`), and one strictly read-only auditor subagent (`tla-auditor`)
with **zero** bundled hooks and **zero** automatic config mutations.

## 1. Install

### Prerequisite: TLA+ Checkers & Zero-Network MCP Binaries

```bash
brew tap artagon/formal
brew install artagon/formal/manyan artagon/formal/tla-rs artagon/formal/tlaplus-tlx artagon/formal/tlauc
brew install artagon/formal/tlaplus artagon/formal/apalache artagon/formal/tlaps artagon/formal/tlapm-mcp
```

Or enter the Nix development shells from `artagon/formal-nix`:

```bash
nix develop github:artagon/formal-nix#tlaplus
nix develop github:artagon/formal-nix#tlaplus-proof
```

### OpenAPM Plugin Installation (`apm`)

```bash
apm install artagon/homebrew-aitools/plugins/artagon-tlaplus --target <claude|codex|copilot|cursor|gemini|opencode|antigravity>
```

### Read-Only Agent (`agents/tla-auditor.md`)

- `agents/tla-auditor.md` omits a `model` frontmatter override so OpenAPM's
  Codex compiler leaves the model unset in `.codex/agents/tla-auditor.toml`
  and Codex inherits the active session model automatically.
- **Codex `sandbox_mode` note:** OpenAPM's generic Markdown-to-TOML agent
  compiler does not automatically inject `sandbox_mode = "read-only"` into
  `.codex/agents/*.toml`. Operators seeking OS-level read-only enforcement in
  Codex should add `sandbox_mode = "read-only"` to
  `.codex/agents/tla-auditor.toml` or run Codex in read-only sandbox mode.

## 2. Five-Surface MCP Configuration (`tla-mcp` & `tlapm-mcp`)

Both `tla-mcp` (from `artagon/formal/tla-rs`) and `tlapm-mcp` (from
`artagon/formal/tlapm-mcp`) are zero-network local `stdio` servers:

| Surface | Config Path | Transport & Key Rules | Trust / Approval Requirement |
| :--- | :--- | :--- | :--- |
| **Claude Code** | Project `.mcp.json` or `~/.claude.json` (`mcpServers`) | Local `stdio` (`command`, `args`, `env`) | Approve project MCP server on prompt |
| **OpenAI Codex** | Project `.codex/config.toml` or `~/.codex/config.toml` (`[mcp_servers.<name>]`) | Local `stdio` (`command`, `args`, `env`, `enabled_tools`) | Trust project directory in Codex |
| **Antigravity (`agy`)** | Project `.agents/mcp_config.json` or `~/.gemini/config/mcp_config.json` (`mcpServers`) | Local `stdio` (`command`, `args`, `env`); if HTTP transport is ever configured, use **`"serverUrl"`** (Antigravity rejects `url` and `httpUrl`) | Trust exact workspace folder; linked Git worktrees require separate approval |
| **GitHub Copilot CLI** | Project `.mcp.json` / `.github/mcp.json` or `~/.copilot/mcp-config.json` (`mcpServers`) | Local `stdio` (`type: "stdio"`, `command`, `args`, `tools`) | Trust workspace folder |
| **GitHub Copilot cloud agent** | Repository Settings -> Copilot -> MCP servers | **`NOT_SUPPORTED`** for host-local `stdio` or loopback verification servers | Cloud sandbox cannot reach host TLA+ binaries or stdio MCP servers |

### Example `stdio` Stanzas (Read-Only Tool Allowlists)

**Claude Code (`.mcp.json`) / Antigravity (`.agents/mcp_config.json`):**

```json
{
  "mcpServers": {
    "tla-mcp": {
      "command": "tla-mcp",
      "args": []
    },
    "tlapm-mcp": {
      "command": "tlapm-mcp",
      "args": []
    }
  }
}
```

**OpenAI Codex (`.codex/config.toml`):**

```toml
[mcp_servers.tla-mcp]
command = "tla-mcp"
args = []
enabled_tools = [
  "validate_spec",
  "list_invariants",
  "check_spec",
  "replay_scenario"
]

[mcp_servers.tlapm-mcp]
command = "tlapm-mcp"
args = []
enabled_tools = ["check", "prove"]
```

**GitHub Copilot CLI (`.github/mcp.json`):**

```json
{
  "mcpServers": {
    "tla-mcp": {
      "type": "stdio",
      "command": "tla-mcp",
      "args": [],
      "tools": [
        "validate_spec",
        "list_invariants",
        "check_spec",
        "replay_scenario"
      ]
    },
    "tlapm-mcp": {
      "type": "stdio",
      "command": "tlapm-mcp",
      "args": [],
      "tools": ["check", "prove"]
    }
  }
}
```

## 3. Verify

1. Confirm `tla-setup`, `tla-model`, `tla-check`, and `tla-proof` appear in `/skills`.
2. Run `skills/tla-setup/scripts/tla-doctor.sh --json` and confirm exit `0` and `"mutations": "none"`.
3. Confirm `/mcp` lists `tla-mcp` / `tlapm-mcp` connected and test `validate_spec` or `list_invariants` on a minimal spec.

## 4. Limits

| Surface / Capability | Status | Reason |
| :--- | :--- | :--- |
| **GitHub Copilot cloud agent** | `NOT_SUPPORTED` | Cloud sandbox cannot reach host `tla-mcp`, `tlapm-mcp`, or JVM/native checkers |
| **`vscode-tlaplus` HTTP MCP** | Not bundled | Coupled to a running VS Code GUI (`vscode-tlaplus#485`) |
| **`mcp-server-quint`** | Rejected | PolyForm Noncommercial 1.0.0 license incompatible with Artagon taps |
| **`apalache-mc server`** | Guarded (`exit 2`) | Lacks `--host` bind flag at `v0.63.0`; requires `APALACHE_ALLOW_WILDCARD_BIND=1` |

## 5. Security

- **Tools that write:** None in `tla-doctor.sh`, `tla-flip-check.sh` (isolated `mktemp -d` with `EXIT` cleanup), or `tla-auditor`. Restrict `tla-mcp` to `validate_spec`, `list_invariants`, `check_spec`, and `replay_scenario` for read-only audits.
- **Data that leaves the machine:** Zero for native checkers and Artagon's patched JVM builds; `tla-doctor.sh` flags telemetry risk if `~/.tlaplus/esc.txt` is missing on unpatched JVM builds.
- **Secrets:** Zero API keys or tokens required.
