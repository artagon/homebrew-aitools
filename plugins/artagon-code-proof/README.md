# `artagon-code-proof`

Strictly clean-room **MIT** OpenAPM plugin (skills, passive metadata-only
Bash 3.2 doctor, and a read-only auditor subagent) providing orchestration and
soundness auditing for three-lane Lean 4 code verification (`breeze`, `flight`,
and `x86_64-linux` `cert`).

> **Clean-Room License Boundary:** This plugin contains **zero** copied source
> files, prompts, or scripts from `facebookresearch/{code-proof,leanified-hoare-logic,proofcert}`
> (which carry a custom non-ML-training license rider). Restricted upstream
> packages live exclusively under `artagon/formal-nix`
> `legacyPackages.<system>.restricted` with explicit operator opt-in.

## Install

Install the clean-room MIT OpenAPM plugin:

```bash
apm install artagon/homebrew-aitools/plugins/artagon-code-proof
```

For optional user-opted restricted upstream toolchains, see
[`artagon/formal-nix`](https://github.com/artagon/formal-nix)
`legacyPackages.<system>.restricted` (never evaluated by default checks or
pushed to public binary caches).

## Skills

| Skill | Use it to | Explicit-only | MCP tools used |
| --- | --- | --- | --- |
| [`code-proof-setup`](skills/code-proof-setup/SKILL.md) | Run passive metadata-only readiness checks via `scripts/code-proof-doctor.sh` (without invoking upstream mutating `preflight.sh`), verify `x86_64-linux` `cert` platform limits, and review `formal-nix` restricted opt-in boundaries | yes in Codex (`$code-proof-setup` via `agents/openai.yaml`) | none (uses `scripts/code-proof-doctor.sh`) |
| [`code-proof-workflow`](skills/code-proof-workflow/SKILL.md) | Choose and execute `breeze`, `flight`, and `cert` verification lanes with mandatory `LEDGER.md` approximation logs, untouched-source `difftest/` + `replay.*` bug confirmation, and explicit trust-base disclosure | no | none (orchestration guidance + local CLI) |

## Read-Only Auditor Agent (`agents/`)

| Agent | Role & Backing Skill |
| --- | --- |
| [`code-proof-auditor`](agents/code-proof-auditor.md) | Strictly read-only (`mutations=none`) ledger, axiom, untouched-source replay, and `cert` check auditor that never invokes upstream's mutating `preflight.sh` |

### Codex `sandbox_mode` Note

`agents/code-proof-auditor.md` omits a `model` frontmatter override so OpenAPM
(`apm install --target codex`) compiles a `.codex/agents/code-proof-auditor.toml`
definition that inherits the active Codex session model automatically. OpenAPM's
generic Markdown-to-TOML agent compiler does not automatically inject
`sandbox_mode = "read-only"` into generated `.codex/agents/*.toml` files; the
auditor enforces `mutations=none` by prompt contract, and operators seeking
OS-level read-only enforcement in Codex should add `sandbox_mode = "read-only"`
to `.codex/agents/code-proof-auditor.toml` or run Codex in read-only sandbox
mode.

## Configure MCP

`artagon-code-proof` registers **zero** MCP servers and **zero** hooks. When
pairing with `artagon-lean` (`lean-lsp-mcp` / `lean-probe`), see
[`skills/code-proof-setup/references/install-harnesses.md`](skills/code-proof-setup/references/install-harnesses.md).

## Verify

1. Confirm `code-proof-setup` and `code-proof-workflow` appear in `/skills`.
2. Run the standalone passive read-only doctor (writes zero files, never runs upstream `preflight.sh`):
   ```bash
   skills/code-proof-setup/scripts/code-proof-doctor.sh --json
   ```
   Expect exit `0`, `"mutations": "none"`, and `"invoked_upstream_preflight": false`.

## Security

- **Tools that write:** None in `code-proof-doctor.sh` or `code-proof-auditor`. Upstream `preflight.sh` mutates build state (`lake build`, `csyntax2sexp-rs` compilation) and MUST NEVER be auto-executed during passive discovery or auditing.
- **Data that leaves the machine:** Zero during passive doctor or audit checks (`ELAN_GITHUB_TOKEN_SOURCE=none` recommended).
- **License isolation:** Restricted non-ML-rider packages stay strictly outside `artagon/homebrew-aitools`.

## License

MIT License — see [`LICENSE`](LICENSE).
