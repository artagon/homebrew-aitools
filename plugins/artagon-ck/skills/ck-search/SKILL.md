---
name: ck-search
description: "Find code by meaning with ck when names or exact words are unknown, select semantic, hybrid, or lexical modes, and confirm hits. Use rtk rg or tgrep for known literals and regexes."
---

# ck search

Skill marker: `artagon-ck/ck-search/v1`.

Read [the search reference](references/search.md) for flags, output fields,
and the MCP tools. Based on the ck agent guide (BeaconBay/ck, Apache-2.0; see
`NOTICE`).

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

1. Check the lanes first: run the ck-setup doctor
   (`../ck-setup/scripts/ck-doctor.sh` relative to this SKILL.md). Only
   `embeddings: yes` allows `--sem` and `--hybrid`. `no` (an Intel macOS
   binary) or `unknown` means they may rank with zero vectors: treat them as
   `UNAVAILABLE` and use `--lex`. No doctor: use the probe in the reference.
2. No index (`index: null`): ask before `ck --index .` (ck-setup); the first
   semantic index downloads a model.
3. Search from the project root, scoped to a path:
   `ck --hybrid --topk 20 --jsonl 'retry after a failed start' scripts/`.
   Use `--sem` for a pure concept, `--lex` for names, `--regex` for patterns.
4. Tune by mode: `--sem` scores run 0 to 1 (default floor 0.6; 0.8 for few
   strong hits); `--hybrid` scores are RRF, about 0.01 to 0.05 (`0.02` filters;
   never 0.5 or more, which drops every hit);
   `--no-snippet` for paths and scores only.
5. Confirm every hit before acting: open the file at the line, or search the
   exact token with `rtk rg` or `tgrep`.

## Evidence

- `--sem` and `--hybrid` hits are `PARTIAL` until confirmed in source.
- `--regex` lines are `SUPPORTED` (literal matches).
- "Nothing found" from ck is `PARTIAL`; an absence claim needs `rtk rg`.

## MCP tools

With the opt-in `ck` server (`ck --serve`): `semantic_search`,
`hybrid_search`, `regex_search`, `index_status`, `reindex`, `health_check`
(ck's own; it is not Agent Mail's).

## Harmless invocation

Example: `ck-search check which ck lanes work here`.

Run the doctor and report `lanes`. Report `mutations=none`.

## Output contract

Return the mode and command, the hits as `file:line` with scores, the
evidence label of each, and which hits were confirmed and how.
