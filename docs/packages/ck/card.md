---
name: ck
kind: formula
domain: code-search-ast-editing
sub_domain: Code Search
order: 70
upstream_label: BeaconBay/ck
upstream_url: https://github.com/BeaconBay/ck
license: MIT OR Apache-2.0
binaries: "`ck` (`--lex`, `--sem`, `--hybrid`, `--serve` MCP)"
mcp_order: 70
mcp_transport: stdio
mcp_entrypoint: "`\"$PREFIX/opt/ck/bin/ck\" --serve`"
mcp_notes: Local BM25 + semantic hybrid code search
---

# `ck` (`artagon/aitools/ck`)

SHA-256-pinned release binary (`glibc >= 2.39` on Linux); `--lex`/`--regex` fully offline; ONNX models cached on first `--sem`

```sh
brew install artagon/aitools/ck
```
