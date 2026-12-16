---
name: codesearch
kind: formula
domain: code-search-ast-editing
sub_domain: Code Search
order: 80
upstream_label: flupkede/codesearch
upstream_url: https://github.com/flupkede/codesearch
license: Apache-2.0
binaries: "`codesearch` CLI + `mcp` / `serve`, native hook subcommands, `pkgshare/integrations/{claude-code,opencode}`"
mcp_order: 80
mcp_transport: stdio / HTTP
mcp_entrypoint: "`\"$PREFIX/opt/codesearch/bin/codesearch\" mcp`"
mcp_notes: "Or `codesearch serve` on loopback `127.0.0.1:39725` (`fastembed` offline CPU embeddings)"
pkgshare_order: 240
pkgshare_assets: "`integrations/{claude-code,opencode}`"
pkgshare_activation: "Opt-in `codesearch hooks claude install` or drop `codesearch.ts` into OpenCode plugins"
---

# `codesearch` (`artagon/aitools/codesearch`)

Source Rust build (`cargo install --locked`, `protobuf`, Linux `openssl@4`); defaults `CODESEARCH_SERVE_HOST=127.0.0.1`, `CODESEARCH_EMBED_PROVIDER=fastembed`, `DO_NOT_TRACK=true`, and blocks `update`/`self-update`/`upgrade` (`exit 2`)

```sh
brew install artagon/aitools/codesearch
```
