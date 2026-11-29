---
name: ast-grep-rules
description: "Author, test, and gate repository ast-grep lint rules, snapshots, and fixes under rules/ and rule-tests/. Use ast-grep for one-off structural searches or rewrites."
---

# ast-grep repository rules

Skill marker: `artagon-ast-grep/ast-grep-rules/v1`.

Read [the rules reference](references/rules.md) for the file layout and a
worked rule. Rule syntax (atomic, relational, composite, metavariables) is in
the `ast-grep` skill's `references/upstream/rule_reference.md`.

## Layout

`sgconfig.yml` at the root names `ruleDirs` (here `rules/`), `testConfigs`
(`rule-tests/`), and `languageGlobs`. One rule per file:
`rules/<language>/<id>.yml` with `id`, `language`, `severity`, `message`,
`rule`, optional `note`, `fix`, `files`, `ignores`. Its test is
`rule-tests/<id>-test.yml` with `valid` and `invalid` snippets; snapshots live
in `rule-tests/__snapshots__/`.

## Procedure

1. Write the smallest rule that matches one invalid snippet; try it first with
   `ast-grep scan --inline-rules` on `--stdin` (see the `ast-grep` skill).
2. Add the rule file and its test with at least 3 `valid` and 3 `invalid`
   cases, including near misses that must not match.
3. Run `ast-grep test --config sgconfig.yml --filter '^ID$'`. A new rule has
   no snapshot: review the printed labels, then accept them with
   `ast-grep test --config sgconfig.yml --filter '^ID$' --update-all`. Never
   `--interactive`.
4. Gate: `ast-grep scan --config sgconfig.yml` must exit 0 on the tree. An
   `error` severity fails pre-commit and CI; fix or exclude findings before
   you land the rule.
5. A `fix`: preview with `ast-grep scan --config sgconfig.yml --filter '^ID$'`
   (it prints the diff), get approval, then add `--update-all`.
6. Pre-commit runs `ast-grep-scan` on every commit and `ast-grep-test` when
   `sgconfig.yml`, `rules/`, or `rule-tests/` change.

## Rules of thumb

- `stopBy: end` on every `inside` and `has`.
- Prefer `any:` of exact patterns over a loose `regex` on text.
- Put the reason in `note`; agents read it when the rule fires.

## Harmless invocation

Example: `ast-grep-rules check the repository rules pass`.

Run `ast-grep test --config sgconfig.yml` and `ast-grep scan --config
sgconfig.yml --inspect summary`. Report `mutations=none`.

## Output contract

Return the rule id and file, the test result per rule, the scan exit code and
finding count, and any snapshot or fix change left for approval.
