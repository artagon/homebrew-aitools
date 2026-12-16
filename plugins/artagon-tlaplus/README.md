# `artagon-tlaplus`

Portable OpenAPM plugin (skills, deterministic Bash 3.2 diagnostics and
flip-check scripts, and a strictly read-only auditor subagent) for the 2026
two-tier TLA+ ecosystem: native non-JVM checkers (`manyan`, `tla-rs`/`tla-mcp`,
`tlx`, `tlauc`) and classic JVM/OCaml oracles (`tlaplus` TLC/SANY, `apalache`,
`tlaps`/`tlapm-mcp`).

## Install

Install native and JVM TLA+ toolchains via `artagon/formal` (or
`artagon/formal-nix` `tlaplus` / `tlaplus-proof` devShells), then install the
plugin via OpenAPM:

```bash
brew tap artagon/formal
brew install artagon/formal/manyan artagon/formal/tla-rs artagon/formal/tlaplus-tlx artagon/formal/tlauc artagon/formal/tlaplus artagon/formal/apalache
brew install artagon/formal/tlaps artagon/formal/tlapm-mcp
apm install artagon/homebrew-aitools/plugins/artagon-tlaplus
```

## Skills

| Skill | Use it to | Explicit-only | MCP tools used |
| --- | --- | --- | --- |
| [`tla-setup`](skills/tla-setup/SKILL.md) | Audit native (`manyan`, `tla`, `tla-mcp`, `tlx`, `tlauc`), JVM/OCaml (`tlc`, `tlasany`, `apalache-mc`, `tlapm`, `tlapm-mcp`), `quint` Apalache path, and telemetry suppression before configuring | yes in Codex (`$tla-setup` via `agents/openai.yaml`) | none (uses `scripts/tla-doctor.sh`) |
| [`tla-model`](skills/tla-model/SKILL.md) | Author clean TLA+ and PlusCal specifications (`Init`, `Next`, `TypeOK`, safety/liveness properties, `.cfg` configs) gated by SANY, `manyan -lint`, and `apalache-mc typecheck` | no | none (`tlasany`, `manyan`, `apalache-mc`, `tlauc`) |
| [`tla-check`](skills/tla-check/SKILL.md) | Run budgeted model checking via `tla-mcp`, native/JVM checkers, differential cross-checks, bundled structural `ast-grep` pre-flight rules for TLA+/`.cfg`/Quint (`assets/ast-grep-rules/`, explicit `--custom-languages allow`), `tla-connect` model-based testing, and deterministic invariant flip tests (`scripts/tla-flip-check.sh`) | no | `tla-mcp` (stdio) |
| [`tla-proof`](skills/tla-proof/SKILL.md) | Author and check unbounded deductive TLA+ proofs with TLAPS (`tlapm --strict --summary`) and `tlapm-mcp` | no | `tlapm-mcp` (stdio) |

## Read-Only Auditor Agent (`agents/`)

| Agent | Role & Backing Skill |
| --- | --- |
| [`tla-auditor`](agents/tla-auditor.md) | Strictly read-only (`mutations=none`) soundness auditor allowlisted exclusively to read-only `tla-mcp` tools (`validate_spec`, `list_invariants`, `check_spec`, `replay_scenario`) and read-only CLI checks (`tlc`, `manyan`, `tlx`, `tla-flip-check.sh`) |

### Codex `sandbox_mode` Note

`agents/tla-auditor.md` omits a `model` frontmatter override so OpenAPM
(`apm install --target codex`) compiles a `.codex/agents/tla-auditor.toml`
definition that inherits the active Codex session model automatically. OpenAPM's
generic Markdown-to-TOML agent compiler does not automatically inject
`sandbox_mode = "read-only"` into generated `.codex/agents/*.toml` files; the
auditor enforces `mutations=none` by prompt contract, and operators seeking
OS-level read-only enforcement in Codex should add `sandbox_mode = "read-only"`
to `.codex/agents/tla-auditor.toml` or run Codex in read-only sandbox mode.

## Configure MCP

Installing this plugin registers **zero** MCP servers and **zero** hooks
automatically. Configure local zero-network `stdio` stanzas for `tla-mcp` and
`tlapm-mcp` with explicit approval using
[`skills/tla-setup/references/install-harnesses.md`](skills/tla-setup/references/install-harnesses.md).

## Verify

1. Confirm `tla-setup`, `tla-model`, `tla-check`, and `tla-proof` appear in `/skills`.
2. Run the passive read-only doctor:
   ```bash
   skills/tla-setup/scripts/tla-doctor.sh --json
   ```
   Expect exit `0` and `"mutations": "none"`.
3. Run the deterministic flip-check gate in an isolated temp sandbox:
   ```bash
   skills/tla-check/scripts/tla-flip-check.sh --help
   ```

## Security

- **Tools that write:** None in `tla-doctor.sh`, `tla-flip-check.sh` (operates strictly inside `mktemp -d` with `EXIT` cleanup), or `tla-auditor`.
- **Data that leaves the machine:** Zero in `tla-mcp`, `tlapm-mcp`, `manyan`, and `tlx`. For classic JVM `tlc` and `apalache-mc`, Artagon builds from immutable CalVer tags with `ExecutionStatisticsCollector` patched default-off across `collect0()`, `isEnabled()`, and `getOptInDNSRecord()`.
- **Server bind guard:** `apalache-mc server` fails closed (`exit 2`) unless `APALACHE_ALLOW_WILDCARD_BIND=1` is explicitly set.

## License

MIT License — see [`LICENSE`](LICENSE).
