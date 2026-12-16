# `artagon-dafny`

Portable OpenAPM plugin (skills, deterministic Bash 3.2 soundness scripts, and a
strictly read-only auditor subagent) for
[`dafny-lang/dafny`](https://github.com/dafny-lang/dafny) (MIT) on `.NET 10`
with pinned `Z3 4.16.0`.

## Install

Install Dafny and its pinned Z3 solver via `artagon/formal` (or the
`artagon/formal-nix` `dafny` devShell), then install the plugin via OpenAPM:

```bash
brew tap artagon/formal
brew install artagon/formal/z3@4.16 artagon/formal/dafny
apm install artagon/homebrew-aitools/plugins/artagon-dafny
```

## Skills

| Skill | Use it to | Explicit-only | MCP tools used |
| --- | --- | --- | --- |
| [`dafny-setup`](skills/dafny-setup/SKILL.md) | Audit local Dafny, `.NET 10`, pinned `z3@4.16`, `.NET` telemetry suppression, `dafny server` log paths, and Linux `XDG_RUNTIME_DIR` readiness before installing or configuring | yes in Codex (`$dafny-setup` via `agents/openai.yaml`) | none (uses `scripts/dafny-doctor.sh` + local CLI) |
| [`dafny-verify`](skills/dafny-verify/SKILL.md) | Author, resolve, verify, stabilize, and compile Dafny specifications and proofs with `dfyconfig.toml`, `--isolate-assertions`, `measure-complexity`, and multi-target backends | no | none (pure `dafny` CLI workflow) |
| [`dafny-audit`](skills/dafny-audit/SKILL.md) | Run deterministic anti-cheat soundness audits via `scripts/dafny-audit.sh`: separate `dafny verify` + `dafny audit`, frozen spec-header SHA-256 diff, bundled structural `ast-grep` rules (`assets/ast-grep-rules/`, explicit `--custom-languages allow`), and static checks for `{:verify false}`, `assume`, `{:axiom}`, `{:extern}`, `decreases *`, and bodyless methods/lemmas | no | none (uses `scripts/dafny-audit.sh` + local `dafny` CLI) |

## Read-Only Auditor Agent (`agents/`)

| Agent | Role & Backing Skill |
| --- | --- |
| [`dafny-auditor`](agents/dafny-auditor.md) | Strictly read-only (`mutations=none`) soundness auditor executing `dafny-audit.sh`, separate `dafny verify` + `dafny audit`, spec-header hash checks, and non-vacuity review without editing source files or configs |

### Codex `sandbox_mode` Note

`agents/dafny-auditor.md` omits a `model` frontmatter override so OpenAPM
(`apm install --target codex`) compiles a `.codex/agents/dafny-auditor.toml`
definition that inherits the active Codex session model automatically. OpenAPM's
generic Markdown-to-TOML agent compiler does not automatically inject
`sandbox_mode = "read-only"` into generated `.codex/agents/*.toml` files; the
auditor enforces `mutations=none` by prompt contract, and operators seeking
OS-level read-only enforcement in Codex should add `sandbox_mode = "read-only"`
to `.codex/agents/dafny-auditor.toml` or run Codex in read-only sandbox mode.

## Configure MCP

`artagon-dafny` ships **zero** MCP servers and **zero** hooks because no
production-grade persistent `dafny server` MCP exists; all workflows run
directly through the local `dafny` CLI and deterministic Bash 3.2 scripts. See
[`skills/dafny-setup/references/install-harnesses.md`](skills/dafny-setup/references/install-harnesses.md)
for five-surface installation, trust boundaries, and Copilot cloud agent limits.

## Verify

1. Confirm `dafny-setup`, `dafny-verify`, and `dafny-audit` appear in `/skills`.
2. Run the passive read-only doctor (writes zero files, makes zero network calls):
   ```bash
   skills/dafny-setup/scripts/dafny-doctor.sh --json
   ```
   Expect exit `0` and `"mutations": "none"`.
3. Run the deterministic audit gate on a `.dfy` file:
   ```bash
   skills/dafny-audit/scripts/dafny-audit.sh --file path/to/Proof.dfy --json
   ```

## Security

- **Tools that write:** None in `dafny-doctor.sh`, `dafny-audit.sh`, or `dafny-auditor`. Installing packages or editing `.dfy` / `dfyconfig.toml` files requires explicit user approval.
- **Data that leaves the machine:** Zero telemetry or network calls during verification or auditing (`DOTNET_CLI_TELEMETRY_OPTOUT=1`, `DOTNET_NOLOGO=1`).
- **Hardening defaults:** Pinned `z3@4.16` prevents silent SMT heuristic shifts from rolling `z3 5.x`; `dafny server` requires a writable `--log-location` outside read-only stores.

## License

MIT License — see [`LICENSE`](LICENSE).
