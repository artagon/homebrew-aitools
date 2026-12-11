---
name: rs-gopls
description: "Evaluates rs-gopls in Go. Use for an rs-gopls trial, semantic navigation, or comparison with official gopls. Do not use for gopls MCP or Rust source navigation."
compatibility: "Requires rs-gopls, the Go SDK, and a stdio LSP client."
---

# rs-gopls

Skill marker: `artagon-language-servers/rs-gopls/v1`.

1. Use the existing rs-gopls connection. Check `rs-gopls version`, the Go SDK, and the selected `go.mod` or `go.work`. The Homebrew formula builds the Rust server directly.
2. Start with go-to-definition on a known cross-package symbol. Check references or implementations on a representative interface, including any build tags that matter. Use one Go LSP per buffer during the trial so you can attribute the results.
3. Compare result coverage before comparing latency. Upstream publishes timings for selected synthetic cases against GoLand on Windows. Use official gopls when you need its Go analyses, experimental MCP, or a second semantic result for a missed symbol.

For requested setup, use `brew install artagon/aitools/rs-gopls`. The stdio LSP launch is `rs-gopls` with no arguments. Keep any client change project-local and make it only on explicit request.

[rs-gopls v0.1.1 setup and benchmark scope](https://github.com/o0olele/rs-gopls/blob/v0.1.1/README.md)

## Harmless invocation

"Use the existing rs-gopls connection to find this interface's implementations." Verify one returned implementation in source.

## Output contract

Return the server version, Go workspace, verified source locations, and any query gaps or fallback used. Attribute timing measurements to their fixture and server.
