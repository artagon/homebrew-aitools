---
name: tgrep-search
description: "Run repeated indexed literal or regex searches with tgrep, including subtree and file-type scoping. Use rtk rg for one-off searches or files edited this session, and tgrep-troubleshoot for index failures."
---

# tgrep search

Skill marker: `artagon-tgrep/tgrep-search/v1`.

Read [the search reference](references/search.md) for flags, output formats,
and verified timings.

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

Files edited this turn also go to `rtk rg`. In a long session with heavy edit
churn, the user may start `tgrep serve .`.

## Procedure

1. Work from the repository root. Run `tgrep status .`. `No index found`
   means no index: use `rtk rg`, or ask before you build one (tgrep-setup).
2. Use this shape: `tgrep [flags] -- 'PATTERN' PATH`. Put every flag before
   `--`. After `--`, everything is a pattern or a path. Without `--`, a
   pattern such as `status` or `index` runs that subcommand.
3. Scope with the index (verified on tgrep 1.2.6):
   - Whole repo: `tgrep -F -- 'name' .`
   - Subtree: `tgrep --index-path .tgrep -F -- 'name' scripts/lib`
   - Glob: `tgrep -g 'scripts/lib/**' -F -- 'name' .` or `--iglob '*.sh'`
     (positive globs do not re-include gitignored files in indexed mode)
   - File type: `tgrep -t sh -F -- 'name' .` or `-T md` (ordered; globs override types)
4. Avoid full scans. A bare subdirectory without `--index-path`, one named
   file, `--no-ignore`, `-u`, `-a`, `--binary`, non-`auto` `-E`, and
   `--no-index` all scan every file. Pass `--no-index` only when a positive
   glob must match ignored files or when reading unindexed edits.
5. Use `-F` for identifiers, `-l` before `-C 3` on broad queries, and `-q`
   for yes or no. Patterns need 3 or more literal characters.
6. Exit `0` match, `1` no match (not an error), `2` error. Read stderr:
   `warning: no index at` can come with exit 0.
7. The index is a snapshot. Confirm files edited this turn, and every
   absence claim, with `rtk rg` over the same scope.

Never search `$HOME` or outside the workspace, commit `.tgrep/`, or start
`tgrep serve` unasked.

## Harmless invocation

Example: `tgrep-search check the index and count uses of project::root`.

Run `tgrep status .`, then `tgrep -c -F -- 'project::root' .`. Report
`mutations=none`.

## Output contract

Return the exact command, whether it used the index (`--stats` shows
`Query plan` or `Brute-force`), the hits or `no match`, any stderr warning,
and which results still need confirmation with `rtk rg`.
