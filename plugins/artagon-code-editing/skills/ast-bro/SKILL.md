---
name: ast-bro
description: "Previews ast-bro pattern rewrites in the terminal or through MCP. Use for a syntax change with its bundled grammar. Do not use for Valhalla Java or language-server renames."
license: MIT
compatibility: "Requires ast-bro 4.10.0 on PATH or an approved ast-bro stdio MCP server."
metadata:
  owner: artagon
  version: "0.1.0"
---

# Preview an ast-bro rewrite

Skill marker: `artagon-code-editing/ast-bro/v1`.

Choose [ast-bro](https://github.com/aeroxy/ast-bro/tree/4.10.0) for a structural change with its built-in parser. Install with `brew install artagon/aitools/ast-bro`. Pattern matching needs no model. Semantic search can download one.

## Check the matches

Run a scoped preview with an explicit language. Single quotes preserve the metavariable in the shell.

```sh
ast-bro run --lang javascript --pattern 'console.log($A)' \
  --rewrite 'console.info($A)' sample.js
```

Use a sample with single- and multiple-argument calls to check what the pattern covers. Check for shadowed names as well. To match a variable number of arguments, test a pattern and replacement with `$$$ARGS` before expanding the scope.

The approved stdio launch command is `ast-bro mcp`. Use its `run` tool with writing disabled. Check the installed schema before translating CLI flags. If the server is absent, use the CLI. The separate `write` tool is unnecessary for a preview.

Only an explicit request to apply the reviewed matches warrants adding `--write`. Verify the resulting diff and run the affected tests. For Java value types select the tap's ast-grep engine instead.

## Harmless invocation

Try `ast-bro Show how console.log calls in sample.js would change.` Omit `--write` and compare the file before and after the preview.

## Output contract

Return the language, files checked, pattern, replacement, matches skipped, and proposed changes. Distinguish preview results from applied edits.
