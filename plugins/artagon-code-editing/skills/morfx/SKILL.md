---
name: morfx
description: "Checks a Morfx transformation plan and reviews staged replacements. Use for a Tree-sitter query or a requested stage. Do not use for project-wide semantic renames."
license: MIT
compatibility: "Requires morfx 0.4.0. The query CLI runs locally. Staging needs the morfx stdio server and a local SQLite database."
metadata:
  owner: artagon
  version: "0.1.0"
---

# Review a Morfx transformation

Skill marker: `artagon-code-editing/morfx/v1`.

Install [Morfx](https://github.com/oxhq/morfx/tree/v0.4.0) with `brew install artagon/aitools/morfx`. Check the scope and language before selecting a transformation. A name can refer to several declarations in different packages.

## Query first

Use the standalone query binary with JSON on stdin. Replace `./sample` with the directory the user named.

```sh
printf '%s\n' '{"scope":{"path":"./sample","language":"go"},"dsl":"func:Example"}' \
  | morfx-file-query
```

Confirm the source spans and the intended declaration. For a read-only review, stop here. The separate file replacement and recipe commands can write files.

## Inspect a stage

Only stage when requested. Use an approved `morfx mcp --db /absolute/local/path/stages.db` connection. Starting a server can create the database. The tap stages changes by default. Omit `--auto-apply` so the server waits for review. If no server is available, report the query result and the proposed replacement.

The `replace` request uses a file path, language, target DSL and replacement. Use a selector that matches one declaration.

```json
{
  "path": "/absolute/path/sample/example.go",
  "language": "go",
  "target_dsl": "func:Example",
  "replacement": "func Example() int { return 2 }"
}
```

Check the returned stage and compare the file with its original content. Keep the database and stage identifier together. The `apply` tool writes the change. Call it only after the user approves that stage and you check for intervening edits.

## Harmless invocation

Try `morfx Locate the Go function Example in the sample directory.` Run only the query.

## Output contract

Report the selector, matched declarations, any ambiguity, and the proposed diff. For a requested stage, give its local database, identifier, and the source comparison.
