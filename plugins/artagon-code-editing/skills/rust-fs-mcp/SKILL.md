---
name: rust-fs-mcp
description: "Checks an exact replacement count with rust-fs-mcp file-replace. Use for a dry run of scoped AST edits. Do not use for command execution or broad filesystem operations."
license: MIT
compatibility: "Requires rust-fs-mcp 0.4.8 over stdio and an ast-grep CLI for AST mode. The CLI can independently verify the match."
metadata:
  owner: artagon
  version: "0.1.0"
---

# Check an AST replacement count

Skill marker: `artagon-code-editing/rust-fs-mcp/v1`.

Install with `brew install artagon/aitools/rust-fs-mcp`. The server inherits the process's file permissions. Use only the named checkout and files. The wrapper selects the tap's Valhalla binary unless `RUST_FS_MCP_AST_GREP` is set.

Use `file-replace` on an existing, approved `rust-fs-mcp` connection. Set AST mode explicitly because the default mode is regex. For a UTF-8 Rust file without a BOM, check one expected call as follows.

```json
{
  "items": [
    {
      "file_path": "src/lib.rs",
      "mode": "ast",
      "lang": "rust",
      "pattern": "$A.unwrap()",
      "replacement": "$A.expect(\"checked\")",
      "expectedReplacements": 1,
      "dryRun": true
    }
  ]
}
```

Inspect the unified diff. A count mismatch requires a fresh read of the source. Keep the expected count until the user changes the scope. Nested matches can collapse to the outermost match. In a batch, check every item and keep the entire call in preview mode.

If the server is unavailable, inspect matches with `ast-grep run --lang rust --pattern '$A.unwrap()' src/lib.rs`. Report that the CLI did not exercise the server's count check. For an explicitly requested write, retain the count guard and check the resulting diff.

[Upstream file replacement behavior](https://github.com/jungho-dev/rust-fs-mcp/blob/v0.4.8/README.md)

## Harmless invocation

Try `rust-fs-mcp Preview exactly one unwrap change in src/lib.rs.` The preview must ignore lookalikes in comments and strings.

## Output contract

List each path, expected and observed counts, encoding or scope limits, diff, and whether the operation wrote anything.
