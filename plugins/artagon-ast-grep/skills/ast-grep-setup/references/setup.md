# ast-grep setup reference

Guide marker: `artagon-ast-grep/setup-ref/v1`.

Verified with `artagon/aitools/ast-grep-valhalla` 0.51.x, `homebrew/core/ast-grep`, `uv`/`uvx`, Claude Code, and OpenAI Codex.

## Install & Upgrade

| Need | Command |
| --- | --- |
| Install with Valhalla Java grammar | `brew install artagon/aitools/ast-grep-valhalla` |
| Upgrade tap build | `brew upgrade artagon/aitools/ast-grep-valhalla` |
| Switch from linked core `ast-grep` | `brew unlink homebrew/core/ast-grep && brew link artagon/aitools/ast-grep-valhalla` |
| Install `uvx` for optional upstream MCP | `brew install homebrew/core/uv` |

Both `artagon/aitools/ast-grep-valhalla` and `homebrew/core/ast-grep` install `ast-grep` and `sg`; they conflict, so only one is linked at a time. `artagon/aitools/ast-grep-valhalla` compiles `artagon/aitools/tree-sitter-java-valhalla` into the binary so JDK `value class` and `value record` declarations parse cleanly instead of producing `ERROR` nodes.

## Doctor JSON Fields

`scripts/ast-grep-doctor.sh [PROJECT_ROOT]` prints one JSON object and writes zero files:

| Field | Meaning |
| --- | --- |
| `active.path`, `active.version` | Active `ast-grep` resolved on `PATH` |
| `others` | Other `ast-grep` or `sg` executables on `PATH` from distinct installations (`sg` beside `active.path` is skipped) |
| `active_keg` | Homebrew Cellar keg `{formula, version}` backing `active.path`, or `null` |
| `shadowed_kegs` | Installed `ast-grep` or `ast-grep-valhalla` Cellar kegs other than `active_keg` |
| `java_grammar` | `valhalla` when `value record P(int x) {}` parses with zero `ERROR` nodes, else `stock` |
| `sgconfig` | `{path, accepted, rules}` from `ast-grep scan --hint --inspect summary` when `sgconfig.yml` or `sgconfig.yaml` exists, or `{path, accepted: false, error}` |
| `mcp.route` | `managed` (`ast-grep-mcp-server` and `mcp-proxy` both present), `fallback` (`uvx` present), or `none` |
| `mcp.managed_server` | `MCP_AST_GREP_COMMAND` when executable, else `ast-grep-mcp-server` on `PATH`, or `null` |
| `mcp.proxy` | `MCP_PROXY_BIN` when executable, else `mcp-proxy` on `PATH`, or `null` |
| `mcp.uvx` | `present` or `missing` |

Exit codes: `0` when the active binary runs, `69` when no working `ast-grep` is found, `64` on invalid CLI usage.

## Optional MCP Registration (Pinned Upstream via `uvx`)

When an agent host benefits from MCP tool calls (`dump_syntax_tree`, `test_match_code_rule`, `find_code`, `find_code_by_rule`), register upstream `ast-grep/ast-grep-mcp` pinned to a commit SHA and pointed at the Valhalla `ast-grep` binary:

```bash
PIN="1e41164726d7ead57c8aa25f74946c4badba7f8a"
SG="$(command -v ast-grep)"
ROOT="$(git rev-parse --show-toplevel)"
```

Claude Code (project scope; omit `--config "${ROOT}/sgconfig.yml"` if the project has no `sgconfig.yml`):

```bash
claude mcp add ast-grep -s project -e AST_GREP_PATH="${SG}" -- \
  uvx --from "git+https://github.com/ast-grep/ast-grep-mcp@${PIN}" ast-grep-server \
  --config "${ROOT}/sgconfig.yml"
```

OpenAI Codex:

```bash
codex mcp add ast-grep --env AST_GREP_PATH="${SG}" -- \
  uvx --from "git+https://github.com/ast-grep/ast-grep-mcp@${PIN}" ast-grep-server \
  --config "${ROOT}/sgconfig.yml"
```

Other MCP clients: register the same `uvx` command and `AST_GREP_PATH` environment variable in the client's MCP configuration after obtaining user approval. Remove with `claude mcp remove ast-grep -s project` or `codex mcp remove ast-grep`.

Note: First startup fetches the pinned commit and Python 3.13 via `uv`; subsequent runs use the local `uv` cache. Passing `--config` with a nonexistent path stops the server on startup. If a local `ast-grep-mcp-server` daemon is already registered, do not register a second `ast-grep` MCP server alongside it.
