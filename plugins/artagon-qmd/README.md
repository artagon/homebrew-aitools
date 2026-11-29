# `artagon-qmd`

Portable OpenAPM plugin (skills + read-only agents) for
[`tobi/qmd`](https://github.com/tobi/qmd) (`@tobilu/qmd` v2.9.0+, MIT) backed by
the local `qmd` CLI and optional shared loopback Streamable HTTP MCP server
(`http://127.0.0.1:8181/mcp`).

## Install

Install the attested Homebrew bottle (bundles Homebrew Node `>=22`,
`better-sqlite3`, `sqlite-vec`, Apple Silicon `mac-arm64-metal`, and the opt-in
`qmd-setup` helper), then install the plugin via OpenAPM:

```bash
brew tap artagon/aitools
brew trust --formula artagon/aitools/qmd
HOMEBREW_VERIFY_ATTESTATIONS=1 brew install artagon/aitools/qmd
apm install artagon/homebrew-aitools/plugins/artagon-qmd
```

Optional guided setup helper (preview first with `--dry-run`):

```bash
qmd-setup --model-profile qwen3 --pull --install-launchagents --install-skills --doctor --dry-run
```

## Skills

| Skill | Use it to | Explicit-only | MCP tools used |
| --- | --- | --- | --- |
| [`qmd-search`](skills/qmd-search/SKILL.md) | Search local Markdown wikis, notes, Obsidian vaults, and docs with BM25, structured `intent:`/`lex:`/`vec:`/`hyde:` hybrid queries, `qmd get`/`multi-get`, and YAML `qmd.metadata` `--filter` ASTs | no | `qmd` (optional; falls back to CLI): `query`, `get`, `multi_get`, `status`, `metadata` |
| [`qmd-setup`](skills/qmd-setup/SKILL.md) | Install `artagon/aitools/qmd`, choose model profiles (`default` vs `qwen3`), size `QMD_EMBED_PARALLELISM`, audit macOS TCC paths, and wire shared loopback HTTP MCP + refresh LaunchAgents | yes in Codex (`$qmd-setup` via `agents/openai.yaml`) | none (uses `scripts/qmd-doctor.sh` + local CLI) |
| [`qmd-troubleshoot`](skills/qmd-troubleshoot/SKILL.md) | Diagnose `UntrustedTapError`, `CI` LLM disables, macOS `launchd` TCC hangs, `libggml-metal` SIGABRT 134, Bun `vec0` failures, HTTP `403`, singular `collection` MCP bugs, and vector/frontmatter drift | no (read-only first reads; explicit approval before any mutation) | none (uses `qmd-doctor.sh` + read-only host checks) |

## Read-Only Agents (`agents/`)

Two strictly read-only (`mutations=none`) custom agents live in `agents/` and
are declared via `.claude-plugin/plugin.json` (`"agents": "./agents/"`):

| Agent | Role & Backing Skill |
| --- | --- |
| [`qmd-researcher`](agents/qmd-researcher.md) | Isolated read-only Markdown knowledge-base research (`intent:`/`lex:`/`vec:`/`hyde:` hybrid queries, plural MCP `collections`, `#docid` + line citations, `SUPPORTED`/`PARTIAL` grading; backed by `qmd-search`) |
| [`qmd-troubleshooter`](agents/qmd-troubleshooter.md) | Strictly read-only triage and setup preflight auditor (`qmd-doctor.sh --json`, `qmd doctor`/`status`, `127.0.0.1:8181/health`, `launchctl print`, TCC + RAM-tier audits, `--dry-run` previews; backed by `qmd-troubleshoot` + read-only `qmd-setup`) |

### Codex `sandbox_mode` Note

Both agent files omit a `model` frontmatter override so OpenAPM
(`apm install --target codex`) compiles clean `.codex/agents/*.toml`
definitions that inherit the active Codex session model automatically. Note that
OpenAPM's generic Markdown-to-TOML agent compiler does not automatically inject
`sandbox_mode = "read-only"` into generated `.codex/agents/*.toml` files; the
agents enforce `mutations=none` via instructions, and operators who want
OS-level read-only enforcement on Codex can set `sandbox_mode = "read-only"` in
the compiled `.codex/agents/qmd-*.toml` files or run Codex in read-only sandbox
mode.

## Configure MCP

Installing this plugin registers **no** MCP servers, **no** hooks, and **no**
LaunchAgents, and never mutates host or repository configuration files. Run
`qmd-setup --print-mcp` to print exact stanzas for your harness, or see
[`skills/qmd-setup/references/install-harnesses.md`](skills/qmd-setup/references/install-harnesses.md).

## Verify

1. Confirm `qmd-search`, `qmd-setup`, and `qmd-troubleshoot` appear in `/skills`.
2. Run the read-only health report (writes zero files; exits `0` when `qmd` is installed, `69` when missing):
   ```bash
   skills/qmd-setup/scripts/qmd-doctor.sh --json
   ```
3. Confirm `/mcp` shows `qmd` connected (if running `com.artagon.qmd-mcp`), and
   run a harmless read-only query expecting `mutations=none`.

## Security

- **Tools that write:** None on the `qmd` MCP server (all five tools are `readOnlyHint: true`). All mutating CLI/setup commands require explicit user approval.
- **Data that leaves the machine:** Zero query or document egress (all GGUF models run locally; network is used only for explicit `brew install` or `qmd pull`).
- **Loopback guard:** `com.artagon.qmd-mcp` binds strictly to `127.0.0.1:8181` with DNS-rebinding `Origin`/`Host` HTTP `403` protection.

## License

MIT License — see [`LICENSE`](LICENSE) and [`NOTICE`](NOTICE).
