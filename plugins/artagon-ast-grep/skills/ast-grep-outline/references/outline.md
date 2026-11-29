# ast-grep outline reference

Guide marker: `artagon-ast-grep/outline-ref/v1`.

Checked with ast-grep 0.51.1 (`ast-grep-valhalla`) on 2026-11-03. The
upstream guide (`upstream/UPSTREAM-SKILL.md`) explains `--items`, `--view`, `--match`,
`--type`, `--pub-members`, and `--json=stream`.

## Languages here

| Language | `outline` |
| --- | --- |
| Python, Java (Valhalla build) | works (checked here) |
| Other languages upstream lists | expected to work; check one file first |
| Bash | finds nothing: use the rule below |

## Bash functions with line numbers

```bash
ast-grep scan --inline-rules "$(cat <<'YAML'
id: bash-functions
language: bash
rule:
  kind: function_definition
  has:
    field: name
    pattern: $NAME
YAML
)" --json=stream FILE \
  | jq -r '"\(.range.start.line + 1): \(.metaVariables.single.NAME.text)"'
```

A `$NAME() { $$$BODY }` pattern does not work: ast-grep reads it as several
nodes and stops with "Multiple AST nodes are detected". Pass a directory
instead of FILE to map every script; run from the project root so
`sgconfig.yml` `languageGlobs` include extensionless scripts.

## Reading order

1. Locate: `rtk rg -l 'name' DIR`, `tgrep -l`, or fff `find_files`.
2. Outline the candidates.
3. Read only the range the outline gives (`sed -n 'START,ENDp' FILE` or the
   file reader with an offset).
4. For callers or blast radius, switch to ripwire; for definitions and
   references, Serena.
