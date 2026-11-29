---
name: fff-search
description: "Find files by approximate name, path, or recent edits using fff MCP, and run its grep or multi_grep tools. Use ck for concept search and rtk rg or tgrep for exhaustive text searches."
---

# fff search

Skill marker: `artagon-fff/fff-search/v1`.

Read [the search reference](references/search.md) for the tools, their
parameters, and how results are ranked.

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

1. fff is MCP only: use its tools when the `fff` server is registered
   (`fff-setup`). Without it, use `rtk rg --files | rtk rg -i 'name'`.
2. A file by name: `find_files` with a short fuzzy query (typos are fine).
   Results rank by match, frecency (files you open often), and Git status.
3. Content: `grep` for one pattern, `multi_grep` for several at once.
   Set `maxResults` to keep the answer small (for example 20).
4. Scope: fff serves the Git root that holds its start directory, not a
   subdirectory; put the path in the query to narrow it.
5. Open the chosen file before acting on it.

## Evidence

- A returned path or line is `SUPPORTED` for that file.
- "Not found" from fff is `PARTIAL`: its scan may skip Git-ignored and
  hidden files and may still be warming. An absence claim needs
  `rtk rg --files -uu -g '!.git'` (ignored and hidden included), or must say
  it covers non-ignored files only.

## Harmless invocation

Example: `fff-search find the agent mail helper script`.

Call `find_files` with `agent mail helper` and `maxResults: 5`, or, without
the server, `rtk rg --files | rtk rg -i 'agent.?mail'`. Report
`mutations=none`.

## Output contract

Return the tool and arguments, the paths or lines, the evidence label, and
the file opened next.
