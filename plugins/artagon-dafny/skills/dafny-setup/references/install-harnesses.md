# Per-Harness Installation, Configuration & Verification (`artagon-dafny`)

`artagon-dafny` ships portable Agent Skills (`dafny-setup`, `dafny-verify`,
`dafny-audit`), deterministic Bash 3.2 scripts (`dafny-doctor.sh`,
`dafny-audit.sh`), and one strictly read-only auditor subagent (`dafny-auditor`)
with **zero** bundled MCP servers and **zero** hooks.

## 1. Install

### Prerequisite: Local Dafny & Pinned Z3

Install from `artagon/formal` (recommended over deprecated `homebrew/core/dafny`
on EOL `.NET 8`):

```bash
brew tap artagon/formal
brew install artagon/formal/z3@4.16 artagon/formal/dafny
```

Or enter the reproducible Nix development shell from `artagon/formal-nix`:

```bash
nix develop github:artagon/formal-nix#dafny
```

### OpenAPM Plugin Installation (`apm`)

```bash
apm install artagon/homebrew-aitools/plugins/artagon-dafny --target <claude|codex|copilot|cursor|gemini|opencode|antigravity>
```

### Read-Only Agent (`agents/dafny-auditor.md`)

- `agents/dafny-auditor.md` omits a `model` frontmatter override so OpenAPM's
  Codex compiler leaves the model unset in `.codex/agents/dafny-auditor.toml`
  and Codex inherits the active session model automatically.
- **Codex `sandbox_mode` note:** OpenAPM's generic Markdown-to-TOML agent
  compiler does not automatically inject `sandbox_mode = "read-only"` into
  `.codex/agents/*.toml`. Operators seeking OS-level read-only enforcement in
  Codex should add `sandbox_mode = "read-only"` to
  `.codex/agents/dafny-auditor.toml` or run Codex in read-only sandbox mode.

## 2. Five-Surface Harness Matrix & MCP Posture

`artagon-dafny` uses the local `dafny` CLI and bundled Bash 3.2 scripts rather
than an immature wrapper MCP daemon. If you also configure auxiliary local MCP
servers on a host, apply these per-surface rules:

| Surface | Config Path | Transport & Key Rules | Trust / Approval Requirement |
| :--- | :--- | :--- | :--- |
| **Claude Code** | Project `.mcp.json` or `~/.claude.json` (`mcpServers`) | Local CLI only for `artagon-dafny` (stdio MCP uses `command`, `args`, `env`) | Approve project tools/servers on prompt |
| **OpenAI Codex** | Project `.codex/config.toml` or `~/.codex/config.toml` (`[mcp_servers.<name>]`) | Local CLI only (`$dafny-setup` explicit-only via `agents/openai.yaml`; add `sandbox_mode = "read-only"` on `.codex/agents/dafny-auditor.toml` if OS-enforced read-only is required) | Trust project directory in Codex |
| **Antigravity (`agy`)** | Project `.agents/mcp_config.json` or `~/.gemini/config/mcp_config.json` (`mcpServers`) | Local CLI only for `artagon-dafny`; if HTTP MCP is ever added, use **`"serverUrl"`** (Antigravity rejects `url` and `httpUrl`) | Trust exact workspace folder; linked Git worktrees require separate approval |
| **GitHub Copilot CLI** | Project `.mcp.json` / `.github/mcp.json` or `~/.copilot/mcp-config.json` (`mcpServers`) | Local CLI only (stdio MCP uses `type: "stdio"`, `command`, `args`, `tools`) | Trust workspace folder |
| **GitHub Copilot cloud agent** | Repository Settings -> Copilot -> MCP servers | **`NOT_SUPPORTED`** for host-local verification binaries or loopback/stdio MCP servers | Cloud sandbox cannot reach host `dafny`/Z3 binaries |

## 3. Verify

1. Confirm `dafny-setup`, `dafny-verify`, and `dafny-audit` appear in `/skills`.
2. Run the passive read-only doctor relative to `skills/dafny-setup/`:
   ```bash
   scripts/dafny-doctor.sh --json
   ```
   Expect exit `0` and `"mutations": "none"`.
3. Run `skills/dafny-audit/scripts/dafny-audit.sh --help` (exit `0`).

## 4. Limits

| Surface / Capability | Status | Reason |
| :--- | :--- | :--- |
| **GitHub Copilot cloud agent** | `NOT_SUPPORTED` | Cloud sandbox lacks host-installed `.NET 10` Dafny and pinned `z3@4.16` |
| **Persistent Dafny MCP server** | Not bundled | No production-grade `dafny server` LSP MCP with `dafny audit` support exists |
| **Linux ARM64 upstream prebuilts** | Source build required | Upstream releases omit `linux-arm64`; use `artagon/formal/dafny` bottles or `artagon/formal-nix` |

## 5. Security

- **Tools that write:** None in `dafny-doctor.sh`, `dafny-audit.sh`, or `dafny-auditor`.
- **Data that leaves the machine:** Zero during verification or auditing when `DOTNET_CLI_TELEMETRY_OPTOUT=1` is set.
- **Secrets:** Zero API keys, OAuth tokens, or credentials required.
