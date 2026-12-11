---
name: ty
description: Uses Astral ty for Python hover, definitions, references, and type diagnostics in an existing Python environment. Use when the project selects ty or needs help with ty import resolution. Do not use for Ruff formatting or linting.
compatibility: Requires the ty binary and a stdio LSP client. Third-party imports use an existing Python environment.
---

# ty

Skill marker: `artagon-language-servers/ty/v1`.

## Setup

Use the active project client by default. Install, configure, or start a
server only when requested.

```sh
brew install artagon/aitools/ty
"$(brew --prefix artagon/aitools/ty)/bin/ty" --version
```

For stdio LSP, run `ty server` using the resolved tap executable. The
tap wrapper uses `TY_UV=off` unless the environment already
defines a nonempty value. Set `TY_UV=off` for an isolated client session that
must keep uv integration disabled. Select the existing interpreter or
virtual environment for the project. Check `environment.python` in the
project configuration when import resolution differs from the editor.

## Navigate

1. Open the Python project root in the client. Run Go to Definition on a
   project import, hover on a typed call, and Find References on a symbol
   with a known cross-file usage.
2. Open the reported definition and check that the import uses the intended
   interpreter or stub. Incremental LSP diagnostics are useful during
   navigation, but unresolved imports and dynamic calls can limit coverage.
3. Run `ty check PATH` with the same environment when asked to confirm a
   diagnostic on disk. If semantic navigation is unavailable, use the
   project's configured Python server or report source matches as candidates.

[ty editor integration](https://docs.astral.sh/ty/editors/),
[language server](https://docs.astral.sh/ty/features/language-server/),
[`TY_UV` behavior](https://github.com/astral-sh/ty/blob/1.4.0/docs/reference/environment.md#ty_uv).

## Harmless invocation

Example: `ty show the type of parse_config in the current Python workspace`.

Use hover in the active client and read the definition if available. When
the client is unavailable, read the source annotation and state its origin.
Report `mutations=none`.

## Output contract

Return the symbol, location, reported type or matching usages, and the
Python environment or missing-import condition that affects the result.
