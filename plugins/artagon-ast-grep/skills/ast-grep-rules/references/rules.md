# ast-grep rules reference

Guide marker: `artagon-ast-grep/rules-ref/v1`.

Checked with ast-grep 0.51.1 on 2026-11-03 against this repository's
`sgconfig.yml`, `rules/bash/no-direct-dotenv-source.yml`, and its test.

## Config

```yaml
ruleDirs:
  - rules
testConfigs:
  - testDir: rule-tests
languageGlobs:
  Bash:
    - codesearch          # basenames only; a path never matches
```

`languageGlobs` makes extensionless scripts parse as Bash for `scan` and
`run`. Entries match basenames, not paths. Add a script there when a rule must
cover it, then confirm with `--inspect entity FILE` (`language=Bash`).

## A worked rule

`rules/bash/no-direct-dotenv-source.yml`:

```yaml
id: no-direct-dotenv-source
language: Bash
severity: error
message: Use scripts/lib/dotenv.sh instead of directly sourcing .env files.
rule:
  any:
    - pattern: source .env
    - pattern: . .env
    # ... one pattern per spelling
note: Directly sourcing .env executes local secret files as shell. Source scripts/lib/dotenv.sh and call dotenv::load instead.
```

`rule-tests/no-direct-dotenv-source-test.yml`:

```yaml
id: no-direct-dotenv-source
valid:
  - |
    source scripts/lib/dotenv.sh
    dotenv::load
invalid:
  - |
    source .env
```

## Commands

| Step | Command | Exit |
| --- | --- | --- |
| Test all rules | `ast-grep test --config sgconfig.yml` | non-zero on a failing case or changed snapshot |
| Test one rule | `ast-grep test --config sgconfig.yml --filter '^ID$'` | same |
| Accept new or changed snapshots | add `--update-all` (`-U`) after reviewing the labels | 0 |
| Only check case validity | `--skip-snapshot-tests` | |
| Scan the tree | `ast-grep scan --config sgconfig.yml` | non-zero when an `error` rule fires |
| One rule on the tree | `ast-grep scan --config sgconfig.yml --filter '^ID$'` | |
| Counts only | `--inspect summary` (on stderr) | |

`--interactive` (`-i`) waits for keys: never in an agent session.

## Severity

`error` fails `scan` and therefore pre-commit (`ast-grep-scan` hook) and CI.
`warning`, `info`, and `hint` report without failing. Start a new rule as
`warning` when the tree still has findings, fix them, then raise it to
`error`.

## Fixes

A rule with `fix:` rewrites matches. `scan` prints the diff; `--update-all`
applies it. Show the diff and get approval first, then run the project tests.
