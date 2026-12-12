---
name: pyrefly
description: Uses Pyrefly for Python hover, definitions, references, and headless semantic queries. Use when the project selects Pyrefly or needs references from the terminal. Do not use for formatting or installing Python dependencies.
compatibility: Requires the pyrefly binary. Editor navigation uses a stdio LSP client. Third-party imports use an existing Python environment.
---

# Pyrefly

Skill marker: `artagon-language-servers/pyrefly/v1`.

## Setup

Use the active project client by default. Install, configure, or start a
server only when requested.

```sh
brew install artagon/aitools/pyrefly
"$(brew --prefix artagon/aitools/pyrefly)/bin/pyrefly" --version
```

For stdio LSP, run `pyrefly lsp` using the resolved tap executable.
Use a trusted existing interpreter. Check the nearest project
configuration before starting analysis in a new checkout. Pyrefly can
execute an interpreter or a discovery command specified by the project.

## Navigate

1. Open the Python workspace in the client. Use Go to Definition on an
   import, then hover and Find References on a known typed symbol. Confirm
   the destination and one cross-file reference in source.
2. For headless references on saved files, use the experimental CLI
   `pyrefly query find-references FILE LINE COLUMN --include-declaration`.
   The input line and UTF-16 column are 1-based. The returned locations use
   0-based LSP positions. Each invocation starts fresh analysis.
3. If results are incomplete, check the interpreter, imports, and project
   include and exclude rules. The CLI query reads saved files and may miss
   dynamic calls or files outside the configured scope. Use the existing
   editor session for unsaved edits or report source matches as candidates.

[Pyrefly editor setup](https://pyrefly.org/en/docs/IDE/),
[pinned query documentation](https://github.com/pyrefly-org/pyrefly/blob/1.5.3/website/docs/query.mdx),
[interpreter configuration](https://github.com/pyrefly-org/pyrefly/blob/1.5.3/website/docs/configuration.mdx#python-interpreter-find-command).

## Harmless invocation

Example: `pyrefly find references to parse_config in the active Python workspace`.

Use the active client and check a returned location in source. If the
client is unavailable, state whether a saved-file query is available.
Report `mutations=none`.

## Output contract

Return the symbol, query mode, file and line for each relevant result, and
the project scope and interpreter when known. State whether unsaved files
or excluded paths affect coverage.
