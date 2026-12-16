# Formal Verification OpenAPM Plugin Contract (`artagon/homebrew-aitools`)

- **Bead:** `E6.1`
- **Status:** Frozen (`2026-12-16`)
- **Applies to:** `plugins/artagon-dafny/`, `plugins/artagon-lean/`, `plugins/artagon-tlaplus/`, `plugins/artagon-code-proof/`
- **Enforcement suites:** `tests/plugin_apm_packaging.bats`, `tests/tap_docs.bats`, `ast-grep scan --config sgconfig.yml`, `apm pack --offline --check-clean`, `claude plugin validate`, `agy plugin validate --json`, `skill-lint` / `skill-eval` (`artagon/aitools/artagon-skills-eval`)

## 1. Directory Layout & Banned Paths

Every formal verification plugin lives under `plugins/<pkg>/` in `artagon/homebrew-aitools` and distributes exclusively through the single OpenAPM marketplace (`apm.yml` plus `.claude-plugin/marketplace.json`, `.agents/plugins/marketplace.json`, and `.github/plugin/marketplace.json`).

### Required Tree

```text
plugins/<pkg>/
├── .claude-plugin/plugin.json
├── .codex-plugin/plugin.json
├── .antigravity-plugin/plugin.json
├── .github/plugin/plugin.json
├── LICENSE                                # SPDX MIT text (non-symlink, non-empty)
├── README.md                              # Plugin overview, skills, agents, and install summary
├── agents/
│   └── <domain>-auditor.md                # Strictly read-only soundness auditor subagent
└── skills/
    ├── <domain>-setup/
    │   ├── SKILL.md
    │   ├── agents/openai.yaml             # policy.allow_implicit_invocation: false
    │   ├── references/install-harnesses.md
    │   └── scripts/<domain>-doctor.sh     # Passive read-only Bash 3.2 JSON diagnostic
    └── <workflow-skills>/
        ├── SKILL.md
        ├── agents/openai.yaml             # dependencies.tools declared for MCP skills
        ├── references/...                 # Optional focused references (relative links stay inside plugin)
        └── scripts/...                    # Optional Bash 3.2 deterministic soundness checkers
```

### Strictly Forbidden Inside `plugins/<pkg>/`

`tests/plugin_apm_packaging.bats` fails closed if ANY of the following exist anywhere inside `plugins/<pkg>/`:

- **Symlinks** anywhere in `plugins/` or marketplace directories.
- **Root-level files:** `plugin.json`, `apm.yml`, `apm.yaml`, `EXTENSION.md`, `.mcp.json`, `mcp.json`, `hooks/`, `hooks.json` (formal plugins ship zero hooks).
- **Recursive banned entries:** `evals/`, `rules/`, `assets/personas/`, `apm.lock*`, `apm.exports.json`, `.copilot-plugin`, `.kimi-plugin`, `kimi.plugin.json`, `.plugin`, `plugin-spec.yaml`, `generated-runtime-manifest.json`, `capabilities.json`, `__pycache__`, `*.pyc`.
- **Forbidden coupling tokens / PII:** `/Users/<name>/`, `ghp_*`, `github_pat_*`, `../../../scripts/`, `sync-mcp.sh`, `artagon-memory-stack`, `artagon-cli-mcp`, `targets: [agent-skills]`, `model = "inherit"`, or relative Markdown links escaping `plugins/<pkg>/`.
- **Eval suites:** Place all prompt/routing/trigger evaluation suites outside `plugins/` under **`tests/plugin-evals/<pkg>/`**.

## 2. M2b 4-Manifest Schema & 1:1 Parity

Each plugin MUST ship **exactly 4** `plugin.json` files with identical `name`, `version` (`X.Y.Z`), `description`, `license` (`"MIT"` — strict SPDX identifier, never `"Proprietary"`), `author` (`{"name": "Artagon"}`), `homepage` (`"https://github.com/artagon/homebrew-aitools"`), and `repository` (`"https://github.com/artagon/homebrew-aitools"`):

1. **`.claude-plugin/plugin.json`:** Includes `"skills": "./skills/"`; omits `"hooks"`; optional `"agents"` only as `.md` path(s).
2. **`.codex-plugin/plugin.json`:** Includes `"skills": "./skills/"`; omits `"hooks"`; includes `"interface"` object (`displayName`, `shortDescription`, `longDescription`, `developerName: "Artagon"`, `category: "Developer Tools"`, `capabilities: ["Interactive"]`).
3. **`.antigravity-plugin/plugin.json`:** Includes `"displayName"` matching `.codex-plugin/plugin.json` `.interface.displayName` verbatim; **MUST omit `"skills"`, `"hooks"`, and `"agents"`**.
4. **`.github/plugin/plugin.json`:** Includes `"skills": "./skills/"`; omits `"hooks"`.

### Clean-Room MIT Requirement (`plugins/artagon-code-proof/`)

- `plugins/artagon-code-proof/` MUST be authored strictly clean-room under **`MIT`** with **zero** copied Meta source files, prompts, or scripts from `facebookresearch/{code-proof,leanified-hoare-logic,proofcert}` (which carry a non-ML-training rider).
- Restricted `facebookresearch/*` packages live exclusively under `artagon/formal-nix` `legacyPackages.<system>.restricted`.

## 3. `agents/openai.yaml` Sidecars

Every skill includes `skills/<skill>/agents/openai.yaml`:

- **`*-setup` skills:** MUST set `policy.allow_implicit_invocation: false` and default to read-only preflight (`*-doctor.sh`, `--dry-run`, preview stanzas) without mutating configs or installing packages unless explicitly authorized.
- **MCP-backed skills** (`lean-prove`, `tla-check`, `tla-proof`): MUST declare `dependencies.tools` entries identifying the required local stdio MCP server (`lean-lsp-mcp`, `lean-probe`, `tla-mcp`, `tlapm-mcp`) and expected transport (`stdio`).

## 4. Five-Surface `references/install-harnesses.md` Contract

Every `*-setup` skill ships `references/install-harnesses.md` documenting exact install commands, MCP configuration stanzas, verification steps, limits, and security posture across all five surfaces:

| Surface | Config Path | Transport & Key Rules | Trust / Approval Requirement |
| :--- | :--- | :--- | :--- |
| **Claude Code** | Project `.mcp.json` or `~/.claude.json` (`mcpServers`) | Local `stdio` (`command`, `args`, `env`) | Approve project MCP server on prompt |
| **OpenAI Codex** | Project `.codex/config.toml` or `~/.codex/config.toml` (`[mcp_servers.<name>]`) | Local `stdio` (`command`, `args`, `env`, `enabled_tools`) | Trust project directory in Codex |
| **Antigravity (`agy`)** | Project `.agents/mcp_config.json` or `~/.gemini/config/mcp_config.json` (`mcpServers`) | Local `stdio` (`command`, `args`, `env`); if HTTP is ever documented, use **`"serverUrl"`** (Antigravity rejects `url`/`httpUrl`) | Trust exact workspace folder; linked Git worktrees require separate approval |
| **GitHub Copilot CLI** | Project `.mcp.json` / `.github/mcp.json` or `~/.copilot/mcp-config.json` (`mcpServers`) | Local `stdio` (`type: "stdio"`, `command`, `args`, `tools`) | Trust workspace folder |
| **GitHub Copilot cloud agent** | Repository Settings -> Copilot -> MCP servers | **`NOT_SUPPORTED`** for host-local stdio/loopback verification servers | Cloud sandbox cannot reach host binaries or loopback MCP |

- All Homebrew installation examples MUST use fully qualified tap names (`artagon/aitools/<name>` for Lean MCPs, `artagon/formal/<name>` for formal compilers/checkers/TLA+ MCPs, and `homebrew/core` names where applicable).

## 5. Read-Only Auditor Subagents (`agents/<domain>-auditor.md`)

Every formal plugin includes one dedicated read-only soundness auditor subagent (`dafny-auditor`, `lean-auditor`, `tla-auditor`, `code-proof-auditor`):

1. **Frontmatter:** Only `name` and `description` — **MUST omit `model`** (never `model: inherit`!).
2. **Contract:** Enforces `mutations=none` (no source edits, no config changes, no installs, no proof/spec rewrites).
3. **Tool allowlists:**
   - `tla-auditor`: allows ONLY read-only `tla-mcp` tools (`validate_spec`, `list_invariants`, `check_spec`, `replay_scenario`) and read-only CLI checks (`tlc`, `manyan`, `tlx`, `tla-flip-check.sh`).
   - `lean-auditor`: allows ONLY read-only `lean-lsp-mcp`/`lean-probe` queries and deterministic checks (`lean-audit.sh`, `lake env leanchecker --fresh`).
   - `dafny-auditor`: allows ONLY read-only verification (`dafny-audit.sh` running separate `dafny verify` + `dafny audit`).
   - `code-proof-auditor`: allows ONLY read-only `code-proof-doctor.sh` + ledger/axiom/replay audits (never mutating upstream `preflight.sh`).
4. **Codex `sandbox_mode` note:** `install-harnesses.md` MUST document that OpenAPM's generic Markdown-to-TOML agent compiler does not automatically inject `sandbox_mode = "read-only"` into `.codex/agents/*.toml`; operators seeking OS-level read-only enforcement in Codex should add `sandbox_mode = "read-only"` or run Codex in read-only sandbox mode.

## 6. Passive `*-doctor.sh` & Deterministic Soundness Script Rules

All `plugins/<pkg>/**/*.sh` scripts MUST obey:

1. **Shebang & permissions:** `#!/bin/bash`, executable (`chmod 0755`), `set -euo pipefail`, zero Bash 4+ constructs (`mapfile`, `readarray`, `declare -A`, `local -n`, `${var,,}`, `[[ -v ]]`, `|&`, `&>>`), passing `/bin/bash -n` (macOS Bash 3.2), Bash 5+ `-n`, `shellcheck --enable=all`, and `ast-grep scan --config sgconfig.yml`.
2. **Passive read-only doctor contract (`dafny-doctor.sh`, `lean-doctor.sh`, `tla-doctor.sh`, `code-proof-doctor.sh`):**
   - Supports `--help` (exit `0`) and `--json` (default or explicit JSON output containing `"mutations": "none"`).
   - Zero file writes, zero network calls, zero `brew`/`nix`/`lake`/`elan`/`dotnet` installs or builds.
   - `lean-doctor.sh` checks `elan`, `lean`, `lake`, `ELAN_GITHUB_TOKEN_SOURCE`, `lean-lsp-mcp`, `lean-probe`, and optional `lean-beam-mcp`.
   - `tla-doctor.sh` checks native (`manyan`, `tla`, `tla-mcp`, `tlx`, `tlauc`), JVM (`tlc`, `tlasany`, `apalache-mc`, `tlapm`, `tlapm-mcp`), `quint` Apalache path, and telemetry suppression status.
   - `code-proof-doctor.sh` is standalone MIT Bash 3.2 reading tool/repo metadata only — **NEVER** invokes upstream's mutating `preflight.sh`.
3. **Deterministic Anti-Cheat / Soundness Gates (with negative-control test fixtures in `tests/plugin-evals/<pkg>/`):**
   - **`dafny-audit.sh` (`artagon-dafny`):** Runs `dafny verify` and `dafny audit` as separate commands (exit non-zero if either fails), checks frozen specification-header SHA-256 diff, and catches `{:verify false}`, `assume false`, `{:axiom}`, and empty/vacuous bodies in negative controls.
   - **`lean-audit.sh` (`artagon-lean`):** Runs `#print axioms` against strict allowlist (`propext`, `Classical.choice`, `Quot.sound`), runs `lake env leanchecker --fresh`, scans for `sorry`/`admit`/`axiom`/`@[implemented_by]`/`@[extern]`/`@[csimp]`/`unsafe`, supports `lake comparator` target-statement checking, and guards against `lean4#15880` stale `.olean` artifacts via clean-build verification.
   - **`tla-flip-check.sh` (`artagon-tlaplus`):** Runs inside isolated `mktemp -d` with `EXIT` cleanup trap, requires passing baseline, asserts `>=1` initial state (`Init` non-empty), rejects syntax/parse errors as failures (never miscounting parse failures as invariant violations), and requires a named invariant counterexample trace on an injected mutant.

## 7. Atomic Registration & Verification Gate (`E6.7`, `E6.8`)

New plugins MUST NOT be committed piecemeal under `plugins/` without simultaneous registration across `apm.yml`, `.claude-plugin/marketplace.json`, `.agents/plugins/marketplace.json`, `.github/plugin/marketplace.json`, `tests/plugin_apm_packaging.bats` (`expected_plugins`), `README.md`, and `ABOUT.md`. Every plugin landing PR MUST pass static skill linting (`skill-lint` / `skill-eval lint` from `artagon/aitools/artagon-skills-eval`) with zero errors, keep subscription-first eval suites under `tests/plugin-evals/<pkg>/` validated via `skill-eval` / `harness-eval` (`auth_mode: "subscription"`), and pass the full packaging gate:

```bash
skill-lint --repo-root . --plugin-dir plugins/<pkg>
harness-eval --repo-root . auth status
apm pack --offline --check-clean
claude plugin validate .
agy plugin validate --json plugins/<pkg>
./scripts/update-tap-docs.sh --check
bats --tap tests/plugin_apm_packaging.bats tests/tap_docs.bats
BATS_TEST_SHELL=/bin/bash bats --tap tests/plugin_apm_packaging.bats tests/tap_docs.bats
ast-grep scan --config sgconfig.yml . .github/workflows
```
