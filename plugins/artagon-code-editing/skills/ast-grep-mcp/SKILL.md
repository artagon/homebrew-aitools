---
name: ast-grep-mcp
description: "Previews structural edits with ast-grep MCP. Use when checking a pattern rewrite or YAML fix against a local checkout. Do not use for symbol resolution or line edits."
license: MIT
compatibility: "Requires the tap's ast-grep-mcp 0.0.2 stdio server or ast-grep-valhalla for the CLI preview."
metadata:
  owner: artagon
  version: "0.1.0"
---

# Preview an ast-grep rewrite

Skill marker: `artagon-code-editing/ast-grep-mcp/v1`.

Use the server built from [spiritledsoftware/ast-grep-mcp](https://github.com/spiritledsoftware/ast-grep-mcp). Other servers with a similar name expose different tools. The tap installs it with `brew install artagon/aitools/ast-grep-mcp`. It selects the tap's Valhalla grammar unless `AST_GREP_BIN` overrides it.

1. Check the active server's tool list and call `ast_grep_version`. Confirm the project root and the language. Limit the request to the named files.
2. For a single pattern, use `ast_grep_search`. Specify `apply: false` whenever a rewrite is present. This example keeps every record parameter.

```json
{
  "lang": "java",
  "paths": ["Shapes.java"],
  "pattern": "value record $NAME($$$ARGS) {}",
  "rewrite": "value record Renamed($$$ARGS) {}",
  "apply": false
}
```

3. For an existing YAML rule, inspect the rule and its scope before calling `ast_grep_scan` with `apply: false`. Check whether each captured expression keeps its meaning. A structural match alone cannot establish symbol identity.
4. If the server is unavailable, preview the same replacement from the checkout.

```sh
ast-grep run --lang java --pattern 'value record $NAME($$$ARGS) {}' \
  --rewrite 'value record Renamed($$$ARGS) {}' Shapes.java
```

Keep the preview separate from the write. `apply: true` applies every match in scope. In the CLI, `--interactive` selects individual changes and `--update-all` applies all matches. Recheck the paths and diff if the files changed.

## Harmless invocation

Try `ast-grep-mcp Preview a rename of the single value record in Shapes.java.` Return the proposed diff with the file unchanged.

## Output contract

Report the engine, language, exact paths, number of matches, proposed diff and any ambiguous matches. State whether the files changed.
