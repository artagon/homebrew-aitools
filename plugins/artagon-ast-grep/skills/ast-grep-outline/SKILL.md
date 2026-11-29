---
name: ast-grep-outline
description: "Map file or directory declarations, exports, imports, and members with line numbers using ast-grep outline. Use for structural overviews; use Ripwire for callers and impact."
---

# ast-grep outline

Skill marker: `artagon-ast-grep/ast-grep-outline/v1`.

Based on the `ast-grep-outline` skill by Herrington Darkholme (MIT, see
[UPSTREAM.md](UPSTREAM.md)); the full upstream guide, with every flag, is in
[references/upstream/UPSTREAM-SKILL.md](references/upstream/UPSTREAM-SKILL.md).

## Where it fits

Find candidate files (`rtk rg -l`, `tgrep -l`, fff `find_files`), outline
them, then read only the range the outline points to. An outline is local
syntax: it does not resolve references, types, or calls.

| Question | Use |
| --- | --- |
| What does this file or directory declare or export? | `ast-grep outline` |
| Who calls it, what breaks if it changes? | `ripwire`, then confirm |
| Where is it defined, what references it? | Serena |

## Commands

- One file: `ast-grep outline FILE` (local structure with member digests).
- Public surface of a directory: `ast-grep outline DIR --items exports`.
- Dependencies: `ast-grep outline PATH --items imports --view signatures`.
- One symbol's members with lines:
  `ast-grep outline FILE --match NAME --type class --view expanded`.
- Narrow by kind: `--type class,function`; hide private members:
  `--pub-members`.
- After an edit: `ast-grep outline $(git diff --name-only HEAD) --items exports`.
- `--json=stream` only when a script post-processes the result.

## Bash and other gaps

`outline` (0.51.1) finds nothing in Bash files. For a shell file, list its
functions with a rule on `function_definition` (a `$NAME() { ... }` pattern
does not parse as one Bash node); the full command is in
[the outline reference](references/outline.md). ripwire's symbol map also
works. Run from the project root so `sgconfig.yml`
`languageGlobs` cover extensionless scripts.

Valhalla Java (`value class`, `value record`) outlines correctly only with the
`ast-grep-valhalla` build (`ast-grep-setup` checks it).

## Evidence

An outline is `SUPPORTED` for what a file declares at the line shown. It never
supports a claim about who uses a symbol.

## Harmless invocation

Example: `ast-grep-outline map the functions in scripts/lib/dotenv.sh`.

Run the Bash function rule from the outline reference on that file. Report `mutations=none`.

## Output contract

Return the command, the items with 1-based lines, what the outline cannot show
(references, calls), and the next file range to read.
