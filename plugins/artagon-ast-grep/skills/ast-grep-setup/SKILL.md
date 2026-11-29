---
name: ast-grep-setup
description: "Install, diagnose, or configure ast-grep and its MCP server, including PATH shadowing, Valhalla grammar, sgconfig.yml, and languageGlobs. Use ast-grep-rules for lint-rule failures."
---

# ast-grep setup

Skill marker: `artagon-ast-grep/ast-grep-setup/v1`.

Read [the setup reference](references/setup.md) for install commands, optional MCP registration per agent CLI, and the doctor JSON fields.

## Check first

Resolve `scripts/ast-grep-doctor.sh` relative to this `SKILL.md` (`DOCTOR`), then run `/bin/bash "${DOCTOR}" [PROJECT_ROOT]`. It prints one JSON object and modifies nothing:
- Active `ast-grep` path and version
- Other `ast-grep` or `sg` binaries on `PATH` and shadowed Homebrew kegs
- Active Java grammar (`valhalla` or `stock`)
- Whether `sgconfig.yml` loads and its effective rule count
- Available MCP route (`managed`, `fallback`, or `none`)

Exit `69` means no working `ast-grep` binary was found on `PATH`.

## Fixes

| Finding | Fix | Needs approval |
| --- | --- | --- |
| No `ast-grep` | `brew install artagon/aitools/ast-grep-valhalla` | yes |
| `java_grammar: stock` | Core `homebrew/core/ast-grep` is active; run `brew unlink homebrew/core/ast-grep && brew link artagon/aitools/ast-grep-valhalla` (or `brew install artagon/aitools/ast-grep-valhalla`) | yes |
| Shadowed core keg | Harmless; remove with `brew uninstall homebrew/core/ast-grep` if unwanted | yes |
| `sgconfig.yml` not accepted | Read `sgconfig.error`, fix the YAML, and rerun the doctor | edit |
| Extensionless script skipped | Add its basename (never a directory path) to `languageGlobs` in `sgconfig.yml`; verify with `ast-grep scan --config sgconfig.yml --inspect entity FILE` | edit |
| Optional MCP wanted | Register pinned upstream `ast-grep/ast-grep-mcp` via `uvx` (or local `ast-grep-mcp-server`); install `uv` first if `mcp.uvx` is `missing` | yes |

`artagon/aitools/ast-grep-valhalla` and `homebrew/core/ast-grep` both install `ast-grep` and `sg`, so only one can be linked at a time.

## MCP server

Optional. The `ast-grep` CLI covers every MCP tool directly.

1. Local Rust server (`mcp.route: managed`): when `ast-grep-mcp-server` and `mcp-proxy` are installed locally, attach via `mcp-proxy` against the per-project server with `--config "${ROOT}/sgconfig.yml"`. Do not register a second `ast-grep` MCP server beside it.
2. Upstream Python server (`mcp.route: fallback`): register pinned `ast-grep/ast-grep-mcp` via `uvx` with `AST_GREP_PATH` pointing to the Valhalla `ast-grep` binary (exact commands in [references/setup.md](references/setup.md)).

Every MCP registration modifies client configuration: show the exact command and obtain user approval before running it.

## Harmless invocation

Example: `ast-grep-setup check this repository's ast-grep`.

Run `scripts/ast-grep-doctor.sh` on the repository root. Report its JSON output and `mutations=none`.

## Output contract

Return the doctor JSON, each finding with its recommended fix and whether it requires approval, and the exact read-only commands executed.
