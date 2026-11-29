---
name: ast-grep
description: "Search and rewrite code by AST structure with ast-grep CLI or MCP, including inline rules and pattern debugging. Use ast-grep-rules for repository lint gates and ast-grep-outline for declaration maps."
---

# ast-grep structural search

Skill marker: `artagon-ast-grep/ast-grep/v1`.

Based on the `ast-grep` skill by Herrington Darkholme (MIT, see
[UPSTREAM.md](UPSTREAM.md)); the upstream guide and rule syntax are in
`references/upstream/`.
Read [the search reference](references/search.md) for recipes and
[the MCP reference](references/mcp-tools.md) for the server tools.

## Choose the tool

| Need | Lane |
| --- | --- |
| One literal or regex search, an exhaustive absence claim | `rtk rg` |
| Many regex sweeps over an indexed repository | `tgrep` |
| Syntax shape, a lint rule, a codemod, a file outline | `ast-grep` |
| Callers, callees, blast radius | `ripwire`, then confirm |
| A concept with unknown words | `ck` (`--hybrid`), then confirm |
| A file by approximate name or path | `fff` (`find_files`) |
| Exact definition, type, references | Serena |

## Procedure

1. Work from the project root so `sgconfig.yml` applies (its
   `languageGlobs` map extensionless Bash scripts). Name the language:
   `--lang bash|java|ts|...`.
2. One node shape: `ast-grep run --pattern 'PATTERN' --lang L PATH`.
   Single-quote patterns; `$X` is one node, `$$$X` a list (in Bash,
   `CMD $$$A` needs an argument: see the reference for every call).
3. Relations or logic (`inside`, `has`, `not`, `all`, `any`): an inline rule
   from a quoted heredoc, `ast-grep scan --inline-rules "$(cat <<'YAML' ...)"`.
   Add `stopBy: end` to every `inside`/`has`.
4. Unsure of the shape: test a snippet with `--stdin`; inspect with
   `--debug-query=cst` or `=pattern`.
5. Parse results with `--json=stream | jq`; lines are 0-based, add 1 when you
   cite `file:line`.
6. Rewrites: run `--rewrite 'NEW'` without `--update-all` and show the diff.
   Apply with `--update-all` only after the user approves. Never use
   `--interactive`.

## Evidence

- A match is `SUPPORTED` for the syntax it shows.
- Zero matches is `PARTIAL`: a wrong node shape also gives zero. Confirm with
  `rtk rg` over the same scope before claiming absence.
- Counts in `.bats` files are `PARTIAL` (`@test` parses with recovery).
- ast-grep sees syntax, not references: use ripwire, then Serena, for callers.

## MCP tools

With the opt-in `ast-grep` server: `dump_syntax_tree`, `test_match_code_rule`,
`find_code`, `find_code_by_rule`. Each has a CLI equivalent.

## Harmless invocation

Example: `ast-grep count eval calls in scripts/lib`.

Run `ast-grep run --pattern 'eval $$$' --lang bash --json=stream scripts/lib | jq -s length`.
Report `mutations=none`.

## Output contract

Return the command, language, matches as 1-based `file:line` or `no match`,
the evidence label, and any unapplied rewrite.
