# Per-Harness Installation, MCP Configuration & Verification (`artagon-qmd`)

`artagon-qmd` ships portable Agent Skills (`qmd-search`, `qmd-setup`,
`qmd-troubleshoot`) and two strictly read-only custom agents (`qmd-researcher`,
`qmd-troubleshooter`) for [`tobi/qmd`](https://github.com/tobi/qmd) v2.9.0+ with
**zero** bundled MCP servers, **zero** hooks, and **zero** automatic
LaunchAgents. Live queries use either the shared local loopback Streamable HTTP
MCP daemon (`http://127.0.0.1:8181/mcp`) or the local `qmd` CLI installed via
`artagon/aitools/qmd`.

## 1. Install

### Prerequisite: Local `qmd` Runtime

Install the attested Homebrew bottle (bundles Homebrew Node `>=22`,
`better-sqlite3`, `sqlite-vec`, Apple Silicon `mac-arm64-metal`, and the opt-in
`qmd-setup` helper):

```bash
brew tap artagon/aitools
brew trust --formula artagon/aitools/qmd
HOMEBREW_VERIFY_ATTESTATIONS=1 brew install artagon/aitools/qmd
```

### OpenAPM Plugin Installation (`apm`)

Install skills and read-only agents for your chosen harness via OpenAPM:

```bash
apm install artagon/homebrew-aitools/plugins/artagon-qmd --target <claude|codex|copilot|cursor|gemini|opencode>
```

| Harness | OpenAPM Target | Deployed Assets |
| --- | --- | --- |
| **Claude Code (`claude`)** | `--target claude` | Native plugin under `.agents/plugins/artagon-qmd` (`skills/` + `agents/`) declared in `.claude/settings.json` |
| **GitHub Copilot CLI (`copilot`)** | `--target copilot` | Native plugin under `.agents/plugins/artagon-qmd` declared in `.github/copilot/settings.json` |
| **OpenAI Codex (`codex`)** | `--target codex` | Skills under `.agents/skills/` + compiled agent TOMLs under `.codex/agents/` |
| **Cursor (`cursor`)** | `--target cursor` | Skills under `.cursor/skills/` + agents under `.cursor/agents/` |
| **Gemini CLI (`gemini`)** | `--target gemini` | Skills under `.agents/skills/` |
| **OpenCode (`opencode`)** | `--target opencode` | Skills under `.opencode/skills/` + agents under `.opencode/agents/` |

> **Note:** The Homebrew formula helper `qmd-setup --install-skills` installs
> the upstream `qmd` skill (`pkgshare/skills/qmd`) bundled by
> `artagon/aitools/qmd`. Use `apm install` above to install the full
> `artagon-qmd` plugin (`qmd-search`, `qmd-setup`, `qmd-troubleshoot`, and both
> read-only agents).

### Read-Only Agents (`agents/qmd-researcher.md`, `agents/qmd-troubleshooter.md`)

- Both agents omit a `model` frontmatter override so OpenAPM's Codex compiler
  leaves the model unset in `.codex/agents/*.toml` and Codex inherits the
  active session model automatically.
- **Codex `sandbox_mode` behavior:** OpenAPM's generic Markdown-to-TOML agent
  compiler does not automatically add `sandbox_mode = "read-only"` to compiled
  `.codex/agents/*.toml` files. Both agents enforce `mutations=none` by prompt
  contract; for OS-level read-only enforcement in Codex, add
  `sandbox_mode = "read-only"` to the generated `.codex/agents/qmd-*.toml`
  files or run Codex in read-only sandbox mode.

## 2. Configure MCP

Start one shared loopback HTTP daemon (`com.artagon.qmd-mcp` on macOS or
`systemd --user` on Linux) listening strictly on `http://127.0.0.1:8181/mcp`,
run `qmd-setup --print-mcp` to preview stanzas, and configure each local
harness with explicit user approval:

| Harness | Config File It Reads | Transport Field & Allowlist | Secret Names & Sign-In | Trust / Approval Step |
| --- | --- | --- | --- | --- |
| **Claude Code** | Project `.mcp.json` or user `~/.claude.json` (`mcpServers`) | `"type": "http"`, `"url": "http://127.0.0.1:8181/mcp"` | None (local loopback) | Approve project server when prompted |
| **OpenAI Codex** | Project `.codex/config.toml` or user `~/.codex/config.toml` (`[mcp_servers.qmd]`) | `url = "http://127.0.0.1:8181/mcp"`, `enabled_tools = ["query", "get", "multi_get", "status", "metadata"]` | None (local loopback) | Trust the project directory in Codex |
| **Antigravity (`agy`)** | Project `.agents/mcp_config.json` or user `~/.gemini/config/mcp_config.json` (`mcpServers`) | **`"serverUrl": "http://127.0.0.1:8181/mcp"`** (Antigravity rejects `url` and `httpUrl`) | None (local loopback) | Trust the exact workspace folder; linked Git worktrees need separate approval |
| **GitHub Copilot CLI** | Project `.mcp.json` / `.github/mcp.json` or user `~/.copilot/mcp-config.json` (`mcpServers`) | `"type": "http"`, `"url": "http://127.0.0.1:8181/mcp"`, `"tools": ["query", "get", "multi_get", "status", "metadata"]` | None (local loopback) | Trust the workspace folder |
| **GitHub Copilot cloud agent** | Repository **Settings -> Copilot -> MCP servers** | **`NOT_SUPPORTED`** for host `127.0.0.1:8181` loopback MCP | None | Cloud sandbox cannot reach host loopback |

### Explicit-Only Invocation Controls (`qmd-setup`)

- **OpenAI Codex:** Enforced via `skills/qmd-setup/agents/openai.yaml`
  (`policy.allow_implicit_invocation: false`). Invoke explicitly with
  `$qmd-setup`.
- **All hosts:** `qmd-setup` defaults strictly to read-only preflight
  (`qmd-doctor.sh`, `qmd status`, `qmd doctor`, `--dry-run`) and forbids
  mutating installs, config writes, or `launchctl` loads without explicit user
  approval.

## 3. Verify

1. Confirm `qmd-search`, `qmd-setup`, and `qmd-troubleshoot` appear in `/skills`.
2. Run the read-only health script (relative to the `qmd-setup` skill directory):
   ```bash
   scripts/qmd-doctor.sh --json
   ```
   Expect exit `0` when `qmd` is installed (exit `69` when missing),
   `"mutations": "none"`, and `"health.status": "ok"` when the loopback daemon
   is active.
3. Run a harmless read-only check expecting `mutations=none`.

## 4. Limits

| Surface / Capability | Status | Reason |
| --- | --- | --- |
| **GitHub Copilot cloud agent** loopback `qmd` MCP | `NOT_SUPPORTED` | Cloud sandbox cannot reach host `http://127.0.0.1:8181/mcp` |
| **`claude.ai` web / hosted sandboxes** | `NOT_SUPPORTED` | Hosted chat cannot reach local loopback MCP or run local `qmd` CLI |
| **macOS `launchd` TCC directories** | Blocked by OS | `qmd update` scans all `index.yml` collections unconditionally; `~/Documents`, `~/Desktop`, `~/Downloads`, and ancestors (`~`, `$HOME`, `/`) hang unattended `launchd` refreshes unless TCC access is granted or updates run interactively |
| **Oversized or empty Markdown files** | Skipped by design | `qmd` skips `.md` files larger than 10 MB or 0 bytes and truncates single result bodies at 262,144 chars |

## 5. Security

- **Tools that write:** None on the `qmd` MCP server (all five tools are
  `readOnlyHint: true`). Both custom agents enforce `mutations=none`. Mutating
  actions (`brew install`, `qmd-setup`, `qmd collection add`, `qmd update`,
  `qmd embed`, `qmd cleanup`, `qmd trust`, `launchctl`) run only via CLI with
  explicit user approval.
- **Data that leaves the machine:** None during indexing, embedding, search, or
  MCP serving. Network traffic occurs only on explicit `brew install` or
  `qmd pull`.
- **Loopback & DNS-rebinding protection:** `com.artagon.qmd-mcp` binds strictly
  to `127.0.0.1:8181`, rejecting spoofed non-loopback `Origin`/`Host` headers
  with HTTP `403`. `qmd-doctor.sh` makes zero file writes and zero network calls
  except `GET http://127.0.0.1:<port>/health`.
- **Secrets:** Zero OAuth scopes, API keys, or bearer tokens required. Keep
  secret/key/certificate directories out of `~/.config/qmd/index.yml`.
