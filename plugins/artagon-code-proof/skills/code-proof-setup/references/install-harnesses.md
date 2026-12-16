# Per-Harness Installation, Configuration & Restricted Boundary (`artagon-code-proof`)

`artagon-code-proof` is a strictly clean-room **MIT** OpenAPM plugin shipping
two skills (`code-proof-setup`, `code-proof-workflow`), one passive Bash 3.2
diagnostic (`code-proof-doctor.sh`), and one read-only auditor subagent
(`code-proof-auditor`) with **zero** copied Meta files, **zero** bundled MCP
servers, and **zero** hooks.

## 1. Install

### OpenAPM Plugin Installation (`apm`)

```bash
apm install artagon/homebrew-aitools/plugins/artagon-code-proof --target <claude|codex|copilot|cursor|gemini|opencode|antigravity>
```

### Optional Companion Tooling & Restricted Upstream Boundary

- **Unrestricted Lean 4 MCP companions (`artagon/aitools`):**
  ```bash
  brew install elan-init
  brew tap artagon/aitools
  brew trust --formula artagon/aitools/lean-lsp-mcp artagon/aitools/lean-probe
  HOMEBREW_VERIFY_ATTESTATIONS=1 brew install artagon/aitools/lean-lsp-mcp artagon/aitools/lean-probe
  ```
- **Restricted upstream `facebookresearch/*` packages (opt-in ONLY):**
  Upstream `facebookresearch/{code-proof,leanified-hoare-logic,proofcert}` carry
  an Apache-2.0 license with a custom non-ML-training rider and are isolated
  exclusively under `artagon/formal-nix` `legacyPackages.<system>.restricted`
  (never in default `packages.<system>` or public binary caches). Review the
  upstream `LICENSE` and opt in explicitly before evaluating restricted Nix
  outputs.

### Read-Only Agent (`agents/code-proof-auditor.md`)

- `agents/code-proof-auditor.md` omits a `model` frontmatter override so
  OpenAPM's Codex compiler leaves the model unset in
  `.codex/agents/code-proof-auditor.toml` and Codex inherits the active session
  model automatically.
- **Codex `sandbox_mode` note:** OpenAPM's generic Markdown-to-TOML agent
  compiler does not automatically inject `sandbox_mode = "read-only"` into
  `.codex/agents/*.toml`. Operators seeking OS-level read-only enforcement in
  Codex should add `sandbox_mode = "read-only"` to
  `.codex/agents/code-proof-auditor.toml` or run Codex in read-only sandbox
  mode.

## 2. Five-Surface Harness Matrix

| Surface | Config Path | Transport & Key Rules | Trust / Approval Requirement |
| :--- | :--- | :--- | :--- |
| **Claude Code** | Project `.mcp.json` or `~/.claude.json` (`mcpServers`) | Local CLI + optional `artagon-lean` stdio MCP (`command`, `args`, `env`) | Approve project tools/servers on prompt |
| **OpenAI Codex** | Project `.codex/config.toml` or `~/.codex/config.toml` (`[mcp_servers.<name>]`) | Local CLI (`$code-proof-setup` explicit-only via `agents/openai.yaml`; add `sandbox_mode = "read-only"` on `.codex/agents/code-proof-auditor.toml` for OS-enforced read-only) | Trust project directory in Codex |
| **Antigravity (`agy`)** | Project `.agents/mcp_config.json` or `~/.gemini/config/mcp_config.json` (`mcpServers`) | Local CLI + optional `artagon-lean` stdio MCP; if HTTP transport is ever configured, use **`"serverUrl"`** (Antigravity rejects `url` and `httpUrl`) | Trust exact workspace folder; linked Git worktrees require separate approval |
| **GitHub Copilot CLI** | Project `.mcp.json` / `.github/mcp.json` or `~/.copilot/mcp-config.json` (`mcpServers`) | Local CLI + optional `stdio` (`type: "stdio"`, `command`, `args`, `tools`) | Trust workspace folder |
| **GitHub Copilot cloud agent** | Repository Settings -> Copilot -> MCP servers | **`NOT_SUPPORTED`** for host-local Lean/CompCert toolchains and local stdio verification servers | Cloud sandbox cannot reach host toolchains or restricted Nix shells |

## 3. Verify

1. Confirm `code-proof-setup` and `code-proof-workflow` appear in `/skills`.
2. Run `skills/code-proof-setup/scripts/code-proof-doctor.sh --json` and verify
   exit `0`, `"mutations": "none"`, and `"invoked_upstream_preflight": false`.

## 4. Limits

| Surface / Capability | Status | Reason |
| :--- | :--- | :--- |
| **GitHub Copilot cloud agent** | `NOT_SUPPORTED` | Cloud sandbox lacks local `elan`/Lean/CompCert tools and restricted Nix opt-in |
| **`cert` lane on macOS or Linux ARM64** | Unsupported upstream | `proofcert` requires `x86_64-linux` (`gcc -E` + `rustc` + CompCert `Csem`) |
| **Upstream `preflight.sh` during passive discovery** | Forbidden | Mutates state (`lake build` and `csyntax2sexp-rs` compilation); run only on explicit approval inside an isolated checkout |

## 5. Security

- **Tools that write:** None in `code-proof-doctor.sh` or `code-proof-auditor`.
- **Data that leaves the machine:** Zero during passive inspection (`ELAN_GITHUB_TOKEN_SOURCE=none` recommended).
- **License boundary:** Clean-room MIT plugin; zero redistributed non-ML-rider assets.
