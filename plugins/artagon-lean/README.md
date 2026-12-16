# `artagon-lean`

Portable OpenAPM plugin (skills, deterministic Bash 3.2 diagnostics and
soundness scripts, and a strictly read-only auditor subagent) for Lean 4,
Lake, and local-first MCP servers (`lean-lsp-mcp`, `lean-probe`).

## Install

Install `elan-init` from `homebrew/core` and the hardened local-first Lean MCP
bottles from `artagon/aitools`, then install the plugin via OpenAPM:

```bash
brew install elan-init
brew tap artagon/aitools
brew trust --formula artagon/aitools/lean-lsp-mcp artagon/aitools/lean-probe
HOMEBREW_VERIFY_ATTESTATIONS=1 brew install artagon/aitools/lean-lsp-mcp artagon/aitools/lean-probe
apm install artagon/homebrew-aitools/plugins/artagon-lean
```

Or enter a Nix shell via `artagon/formal-nix`:

```bash
nix develop github:artagon/formal-nix#lean
nix develop github:artagon/formal-nix#lean-hermetic
```

## Skills

| Skill | Use it to | Explicit-only | MCP tools used |
| --- | --- | --- | --- |
| [`lean-setup`](skills/lean-setup/SKILL.md) | Audit `elan`, `lean`, `lake`, `ELAN_GITHUB_TOKEN_SOURCE`, `lean-lsp-mcp`, `lean-probe`, and optional `lean-beam-mcp`, then wire local stdio MCP stanzas across harnesses | yes in Codex (`$lean-setup` via `agents/openai.yaml`) | none (uses `scripts/lean-doctor.sh` + local CLI) |
| [`lean-prove`](skills/lean-prove/SKILL.md) | Prove and refactor Lean 4 theorems iteratively using warm LSP/REPL feedback, local search, multi-attempt tactics, and proof profiling | no | `lean-lsp-mcp` (stdio) and `lean-probe` (stdio) |
| [`lake-project`](skills/lake-project/SKILL.md) | Configure and build Lake projects (`lakefile.toml`, `lake-manifest.json`, `lean-toolchain`), OS sandboxing (`--sandbox`), Mathlib/Lake caches, and dual-lane Nix builds | no | none (`lake` CLI) |
| [`lean-audit`](skills/lean-audit/SKILL.md) | Run deterministic anti-cheat soundness audits via `scripts/lean-audit.sh`: `#print axioms` allowlist, `lake env leanchecker --fresh`, `lake comparator`, bundled structural `ast-grep` rules (`assets/ast-grep-rules/`, explicit `--custom-languages allow`), static scan, and stale `.olean` guard | no | none (`scripts/lean-audit.sh`, `lean`, `lake`) |

## Read-Only Auditor Agent (`agents/`)

| Agent | Role & Backing Skill |
| --- | --- |
| [`lean-auditor`](agents/lean-auditor.md) | Strictly read-only (`mutations=none`) soundness auditor executing `lean-audit.sh`, `lake env leanchecker --fresh`, `#print axioms` verification, and read-only `lean-lsp-mcp`/`lean-probe` inspection without editing proofs or project configs |

### Codex `sandbox_mode` Note

`agents/lean-auditor.md` omits a `model` frontmatter override so OpenAPM
(`apm install --target codex`) compiles a `.codex/agents/lean-auditor.toml`
definition that inherits the active Codex session model automatically. OpenAPM's
generic Markdown-to-TOML agent compiler does not automatically inject
`sandbox_mode = "read-only"` into generated `.codex/agents/*.toml` files; the
auditor enforces `mutations=none` by prompt contract, and operators seeking
OS-level read-only enforcement in Codex should add `sandbox_mode = "read-only"`
to `.codex/agents/lean-auditor.toml` or run Codex in read-only sandbox mode.

## Configure MCP

Installing this plugin registers **zero** MCP servers and **zero** hooks
automatically. Configure local `stdio` stanzas for `lean-lsp-mcp` and
`lean-probe` (`lean-probe mcp`) with explicit approval using
[`skills/lean-setup/references/install-harnesses.md`](skills/lean-setup/references/install-harnesses.md).

## Verify

1. Confirm `lean-setup`, `lean-prove`, `lake-project`, and `lean-audit` appear in `/skills`.
2. Run the passive read-only doctor:
   ```bash
   skills/lean-setup/scripts/lean-doctor.sh --json
   ```
   Expect exit `0` and `"mutations": "none"`.
3. Run the deterministic audit gate on a Lean 4 file:
   ```bash
   skills/lean-audit/scripts/lean-audit.sh --file path/to/Proof.lean --theorem my_theorem --json
   ```

## Security

- **Tools that write:** None in `lean-doctor.sh`, `lean-audit.sh`, `lean-auditor`, or `lean-probe`.
- **Data that leaves the machine:** Zero by default. `artagon/aitools/lean-lsp-mcp` unions all 4 remote search tools into `LEAN_MCP_DISABLED_TOOLS` and sets `LEAN_LOOGLE_LOCAL_ONLY=true`; `artagon/aitools/lean-probe` sets `LEAN_PROBE_AUTO_BUILD=0`, `LEAN_PROBE_ALLOW_REPL_DOWNLOAD=0`, and `ELAN_GITHUB_TOKEN_SOURCE=none`.
- **Loopback enforcement:** Both wrappers reject non-loopback `--host` binds with `exit 2`.

## License

MIT License — see [`LICENSE`](LICENSE).
