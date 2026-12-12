---
name: gopls
description: "Navigates Go with official gopls. Use for definitions, references, diagnostics, rename previews, or gopls MCP queries. Do not use for rs-gopls trials or plain text search."
compatibility: "Requires gopls, the Go SDK, and a stdio LSP client or an existing stdio gopls MCP connection."
---

# gopls

Skill marker: `artagon-language-servers/gopls/v1`.

1. Find the worktree and the relevant `go.mod` or `go.work`. Check `gopls version` and make sure the client's Go SDK, build tags, and environment match the build you want to inspect.
2. Use the connected Go LSP for definitions, references, implementations, or diagnostics. Verify a known cross-package symbol first. Use the returned file and range to confirm the declaration before acting on callers or a rename.
3. With an existing gopls MCP connection, query saved files in the intended worktree. Detached MCP is experimental and read-only. Its rename tool returns a proposed diff for review. For unsaved changes, use the editor's LSP. If neither connection is available, use `rtk rg` to find candidates and confirm them in source and with the relevant Go test.

For requested setup, install with `brew install artagon/aitools/gopls`. The stdio LSP launch is `gopls serve`. The detached stdio MCP launch is `gopls mcp`. Keep client changes project-local and make them only on explicit request.

[Go workspace setup](https://go.dev/gopls/workspace) · [gopls MCP](https://go.dev/gopls/features/mcp)

## Harmless invocation

"Use gopls to find the definition of this imported Go symbol." Query the existing connection and read the returned declaration.

## Output contract

Return the worktree, server and transport, verified file and range, and the build context or coverage gaps that affect the result.
