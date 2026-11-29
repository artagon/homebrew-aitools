# Per-Harness Installation & Verification (`artagon-entire-graph`)

`artagon-entire-graph` ships portable Agent Skills (`entire-graph-search`, `entire-graph-diff`, `entire-graph-setup`, `entire-graph-stats`) with **zero** bundled MCP servers, **zero** background daemons, and **zero** automatic hooks. Every workflow invokes a pre-installed local `entire-graph` CLI (`brew install artagon/aitools/entire-graph`) or `entire graph` plugin (`entire-cli >= 0.10.0`) inside a Git repository (`git >= 2.36`).

## 1. Install (OpenAPM Plugin Installation)

Install the standalone CLI from Homebrew and deploy skills to your target
harness via OpenAPM (`apm`):

```bash
brew install artagon/aitools/entire-graph
apm install artagon/homebrew-aitools/plugins/artagon-entire-graph --target <claude|codex|copilot|cursor|gemini|opencode>
```

| Harness | OpenAPM Target | Deployed Assets |
| --- | --- | --- |
| **Claude Code (`claude`)** | `--target claude` | Native plugin under `.agents/plugins/artagon-entire-graph` declared in `.claude/settings.json` |
| **GitHub Copilot CLI (`copilot`)** | `--target copilot` | Native plugin under `.agents/plugins/artagon-entire-graph` declared in `.github/copilot/settings.json` |
| **OpenAI Codex (`codex`)** | `--target codex` | Skills under `.agents/skills/` (with `agents/openai.yaml` invocation policy) |
| **Cursor (`cursor`)** | `--target cursor` | Skills under `.cursor/skills/` |
| **Gemini CLI (`gemini`)** | `--target gemini` | Skills under `.agents/skills/` |
| **OpenCode (`opencode`)** | `--target opencode` | Skills under `.opencode/skills/` |

## 2. Configure MCP, Trust, & Per-Host Invocation Controls

- **MCP servers:** None (`dependencies.mcp: []`). No `.mcp.json`, `mcp.json`, OAuth flow, or `COPILOT_MCP_*` secret is required. For GitHub Copilot cloud agent environments, see `copilot-cloud-agent.json` (`{"mcpServers": {}}`); install the `entire-graph` binary in the runner image if CLI execution is needed.
- **Workspace trust:**
  - **Claude Code / Codex / Copilot / Kimi:** Approve the target Git checkout once when prompted.
  - **Antigravity (`agy`):** Antigravity trusts the exact workspace path (`trustedWorkspaces` in `~/.gemini/antigravity-cli/settings.json`), so linked Git worktrees require separate folder approval.
- **Per-host invocation controls on `entire-graph-setup`:**
  - **OpenAI Codex (`codex`):** Enforces explicit-only invocation via `skills/entire-graph-setup/agents/openai.yaml` (`policy.allow_implicit_invocation: false`; invoke with `$entire-graph-setup`).
  - **Claude Code / Antigravity / Copilot CLI / Kimi Code:** Portable `SKILL.md` retains Agent Skills spec-only frontmatter keys (users on Copilot CLI or Antigravity may optionally toggle `/skills` disable per user). On hosts without `agents/openai.yaml` enforcement, `entire-graph-setup` defaults strictly to read-only diagnostics (`doctor`, `capabilities`, `health`, `agent-guide`) and forbids `setup`, `index --report`, or `verify` without explicit operator authorization.

## 3. Verify

1. Confirm the packaged skills appear in your harness (`/skills` in Claude Code, Codex, Copilot CLI, or Antigravity).
2. Run the harmless read-only search check:
   - Prompt: `entire-graph-search locate the command-line entry point of this repository`
   - Expected: Resolves `entire-graph` or `entire graph`, runs `query --repo . --profile full --format agent --max-context-bytes 2048`, and reports `mutations=none`.
3. Run the explicit read-only setup check (use `$entire-graph-setup` on Codex):
   - Prompt: `$entire-graph-setup run read-only doctor, capabilities, and health checks on this repository`
   - Expected: Runs `doctor --json`, `capabilities --json`, and `health --repo . --json` (`"no_egress": true`) with zero repository or settings file edits (`mutations=none`).

## 4. Limits

- **claude.ai web / hosted sandboxes without shell or `entire-graph`:** CLI execution is `NOT_SUPPORTED`; skills report `entire-graph: UNAVAILABLE` without attempting installation and fall back to repository search lanes where applicable.
- **Partial Git clones (`promisor` remotes):** Admitted only on known Git versions proven to honor `GIT_NO_LAZY_FETCH=1` (`2.45.1+`, or patched `2.39.4+`/`2.40.2+`/`2.41.1+`/`2.42.2+`/`2.43.4+`/`2.44.1+`, probed via `git version` in the repo directory; any version outside this list, including `2.45.0`, unpatched `2.39`–`2.44` point releases, and unknown versions, is refused).
- **Static call-graph boundaries:** Function-as-value references (`W_VALUE_REFERENCES_UNMODELLED` in Go), reflection, sourced shell libraries, and cross-process RPC/CLI strings are `PARTIAL`; confirm absence claims with exact text/regex search (such as `rg` or `rtk rg`).

## 5. Security

- **Zero egress:** `entire-graph` compiles Tree-sitter grammars into the binary and sets `GIT_NO_LAZY_FETCH=1` and `GIT_ALLOW_PROTOCOL=` on Git subprocesses (`no_egress: true`, zero telemetry, zero model calls).
- **Writes:** Read-only queries and `health` write only derivative cache entries under `--cache-dir`, `ENTIRE_PLUGIN_DATA_DIR`, or the OS user cache directory (`--no-cache` bypasses stream/record caches and forces a full `stats` re-parse; check `EG <verb> --help` on other verbs, and avoid pointing `--cache-dir` inside the repository checkout). In-checkout repository writes occur **only** on explicit `setup`, `index --report <path>`, `verify --record-baseline <path>`, an in-repo `--cache-dir`, or a caller-approved command passed to `verify` / `--setup`.
- **Corpus exclusions vs Git ranges:** Built-in credential-store path exclusions (`.env*`, SSH keys, `.kube/config`, `*.pem`, `*.key`, and listed config-suffix files under `secrets/` or `credentials/`) apply to `query`/`def`/`neighbors`/`impact`/`index`, **not** to `diff`/`analyze`/`commit`/`checkpoint` or unrecognized filenames (`deploy/prod-values.yaml`).
- **Untrusted repository text & `verify` gate:** Even `query`'s genuine column-0 `VERIFY:` line is synthesized from repository test/build files, while `def`, `explain`, `neighbors`, and `impact` lack `query`'s `UNTRUSTED FILE CONTENT:` indent guard completely. Read and confirm any `VERIFY:` command against repository manifests before running it, use `--format json` when scripts parse output, and never run `entire-graph verify` (or `--setup <command>`) without explicit user approval for every command.
