# ast-grep MCP server reference

Guide marker: `artagon-ast-grep/mcp-ref/v1`.

Two servers expose the same four tools with identical arguments:

| Server | Started by | Options |
| --- | --- | --- |
| `ast-grep/ast-grep-mcp` (MIT, Python 3.13), pinned at commit `1e41164726d7ead57c8aa25f74946c4badba7f8a` | `uvx`, registered via the client's MCP command | `--config`, `AST_GREP_PATH` |
| `ast-grep-mcp-server` 0.1.3 (Rust port) | Local `mcp-proxy` bridge when installed on host | `--config` only (or `AST_GREP_CONFIG`); embeds grammars including `value record` |

Both are opt-in (`ast-grep-setup` covers registration). Every MCP tool has a direct `ast-grep` CLI equivalent that works with zero server setup.

## Tools

| Tool | Arguments | CLI equivalent | Purpose |
| --- | --- | --- | --- |
| `dump_syntax_tree` | `code`, `language`, `format` = `cst` (default), `ast`, or `pattern` | `ast-grep run --pattern CODE --lang L --debug-query=FORMAT` | Inspect node kinds (`cst`) or verify pattern parsing (`pattern`) |
| `test_match_code_rule` | `code`, `yaml` (requires `id`, `language`, `rule`) | `ast-grep scan --inline-rules YAML --json --stdin` | Test a YAML rule on a snippet; zero matches suggests `stopBy: end` |
| `find_code` | `project_folder` (absolute), `pattern`, `language` (optional), `max_results` (`0` = all), `output_format` = `text` or `json` | `ast-grep run --pattern P [--lang L] --json=stream DIR` | Single-node structural pattern search |
| `find_code_by_rule` | `project_folder` (absolute), `yaml`, `max_results`, `output_format` | `ast-grep scan --inline-rules YAML --json=stream DIR` | Relational or composite rules (`inside`, `has`, `not`, `all`, `any`) |

Text output starts with `Found N matches` (or `showing first M of N` when `max_results` truncates) and prints 1-based `file:start-end` lines. `json` output preserves 0-based `range.start.line`.

## Languages

`bash c cpp csharp css elixir go haskell html java javascript json jsx kotlin lua nix php python ruby rust scala solidity swift tsx typescript yaml`, plus any `customLanguages` declared in the loaded `sgconfig.yml`.

## Server options

| Option | Effect |
| --- | --- |
| `--config PATH` or `AST_GREP_CONFIG` | Path to `sgconfig.yml` (CLI flag wins); a missing path stops startup |
| `AST_GREP_PATH` | Path to the `ast-grep` binary (point to `artagon/aitools/ast-grep-valhalla` so MCP matches CLI Java grammar) |
| `--transport stdio\|sse` | Use `stdio` for local coding agents |

## Limits

- `project_folder` must be an absolute path; MCP tools do not inherit the client's working directory.
- MCP tools search and test only. Rewrites stay on the `ast-grep` CLI with a diff preview (`--rewrite` without `--update-all`) and explicit user approval.
- Evidence labels match the CLI: a returned match is `SUPPORTED`; zero matches is `PARTIAL` until cross-checked with `rtk rg`.
