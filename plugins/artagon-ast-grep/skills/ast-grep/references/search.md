# ast-grep search reference

Guide marker: `artagon-ast-grep/search-ref/v1`.

Checked with ast-grep 0.51.1 (the `ast-grep-valhalla` build) on 2026-11-03.
The upstream guide in `upstream/UPSTREAM-SKILL.md` and the rule syntax in
`upstream/rule_reference.md` cover the full language; this page adds what
differs here.

## Project config

Run from the project root. `ast-grep` finds `sgconfig.yml` there and applies
it: `ruleDirs`, `testConfigs`, and `languageGlobs`. In this repository,
`languageGlobs: {Bash: [codesearch]}` makes the extensionless
`scripts/codesearch` parse as Bash; without it, ast-grep skips the file. Glob
entries match file basenames: `scripts/codesearch` or `**/scripts/codesearch`
never matches (checked with 0.51.1). Prove a file is parsed with
`ast-grep scan --config sgconfig.yml --inspect entity FILE`, which prints
`entity|file|FILE: language=Bash` (`--inspect summary` counts walked files,
not parsed ones). A pattern search with `run` uses `languageGlobs` too.

## Patterns

- `$X` matches one node, `$$$X` a list of nodes, `$_` one node without
  capture. A list may be empty only where the grammar allows an empty list:
  in Bash, `CMD $$$A` binds the `argument` field and needs at least one
  argument. A metavariable name is upper case.
- A pattern matches a whole node. `env::var($E)` does not match
  `std::env::var("X")`; try the qualified form too.
- Bash: match a function with `kind: function_definition` and capture its
  name with `has: {field: name, pattern: $NAME}` (a `$NAME() { ... }` pattern
  does not parse as one node). Every call of `dotenv::load`, with or without
  arguments and inside `$(...)`, but not its definition, is the rule
  `{kind: command, has: {field: name, regex: '^dotenv::load$'}}`;
  `dotenv::load $$$A` misses calls with no arguments. Search
  `namespace::name` text with `rtk rg` to cross-check.
- `.bats` files are not Bash: `@test` blocks parse through error recovery,
  which can drop commands without an `ERROR` node (3 of 11 calls in
  `tests/dotenv.bats`). Counts and misses in `.bats` files are `PARTIAL`;
  confirm with `rtk rg`.
- Single-quote every pattern in the shell so `$X` reaches ast-grep.

## Inline rules from a heredoc

```bash
ast-grep scan --inline-rules "$(cat <<'YAML'
id: eval-in-function
language: bash
rule:
  pattern: eval $$$ARGS
  inside:
    kind: function_definition
    stopBy: end
YAML
)" scripts/lib
```

The quoted `'YAML'` delimiter keeps every `$` literal; no `\$` escapes.
Several rules go in one string separated by `---`.

## Test before searching

```bash
printf '%s\n' 'f() { eval "$x"; }' \
  | ast-grep scan --inline-rules "$RULE" --stdin --json
ast-grep run --pattern 'eval $$$A' --lang bash --debug-query=pattern
ast-grep run --lang bash --pattern 'f() { eval "$x"; }' --debug-query=cst
```

`--debug-query` prints the tree of the `--pattern` text: pass the code you want
to inspect as the pattern with `=cst` to see its node kinds, or your real
pattern with `=pattern` to see how ast-grep reads it (`=ast` hides
punctuation).

## Zero matches

Zero matches means "absent" or "wrong shape". In order:

1. Test the pattern on a snippet you know contains the code.
2. Compare `--debug-query=pattern` with the target's `--debug-query=cst`.
3. Swap a `pattern` for `kind` plus `has`/`inside` with `stopBy: end`.
4. Confirm absence with `rtk rg` over the same paths before reporting it.

## JSON output

`--json=stream` prints one match per line (`--json` prints one array). Each
match has `file`, `text`, `range.start.line` (0-based), `lines`, `language`,
and `metaVariables.single` / `metaVariables.multi`.

```bash
ast-grep run --pattern 'eval $$$A' --lang bash --json=stream scripts \
  | jq -r '"\(.file):\(.range.start.line + 1): \(.lines)"'
```

## Rewrites

1. Preview: `ast-grep run --pattern 'OLD' --rewrite 'NEW' --lang L PATH`
   prints a diff and changes nothing.
2. Show the diff to the user and get approval.
3. Apply: the same command with `--update-all` (`-U`).
4. Re-run the search; it should find no `OLD`. Run the project tests.

`--interactive` waits for keys, so an agent must never use it.

Renaming a Bash command: rewrite the `command_name` node, which covers calls
with and without arguments and leaves the definition (`name: word`) alone:

```bash
ast-grep scan --inline-rules "$(cat <<'YAML'
id: rename-load
language: bash
rule: {kind: command_name, regex: '^dotenv::load$'}
fix: dotenv::load_env
YAML
)" .
```

Then compare with `rtk rg -n 'dotenv::load\b'`: `.bats` files and strings can hold
calls that the rule does not reach.

## Valhalla Java

The `ast-grep-valhalla` build parses JDK value classes and records:

```bash
ast-grep run --lang java --pattern 'value record $NAME($$$P) { $$$B }' src
ast-grep run --lang java --pattern 'value class $NAME { $$$B }' src
```

The core `ast-grep` formula's stock grammar parses these as `ERROR` nodes, so
the same search finds nothing. `ast-grep-setup` checks which grammar runs.
