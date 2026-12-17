---
name: qmd
kind: formula
domain: memory-documents-compression
sub_domain: Document Search
order: 50
upstream_label: tobi/qmd
upstream_url: https://github.com/tobi/qmd
license: MIT
binaries: "`qmd`, `qmd-setup`, `pkgshare/{skills,apm/qmd,plugins/artagon-qmd}`"
mcp_order: 160
mcp_transport: stdio / HTTP
mcp_entrypoint: "`\"$PREFIX/opt/qmd/bin/qmd\" mcp`"
mcp_notes: "Pass `--http` for loopback `127.0.0.1:8181`"
pkgshare_order: 110
pkgshare_assets: "`skills/qmd-{search,setup,troubleshoot}`, `apm/qmd/{apm.yml,skills/}`, `plugins/artagon-qmd/`"
pkgshare_activation: "`qmd-setup --install-skills`, `aitools-skills sync --tap artagon/aitools --formula qmd`, or `apm install`"
---

# `qmd` (`artagon/aitools/qmd`)

Source TypeScript/Node build pruning foreign `prebuilds/*`; exports `QMD_SOURCE_MODE=0`; local SQLite BM25 + `sqlite-vec` + GGUF reranking; opt-in `qmd-setup`

```sh
brew install artagon/aitools/qmd
```
