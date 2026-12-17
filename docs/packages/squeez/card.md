---
name: squeez
kind: formula
domain: memory-documents-compression
sub_domain: Token Compression
order: 100
upstream_label: claudioemmanuel/squeez
upstream_url: https://github.com/claudioemmanuel/squeez
license: Apache-2.0
binaries: "`squeez` CLI + `squeez mcp`, `NOTICE`, `pkgshare/{skills,apm/squeez,plugins/artagon-squeez}`"
mcp_order: 240
mcp_transport: stdio
mcp_entrypoint: "`\"$PREFIX/opt/squeez/bin/squeez\" mcp`"
mcp_notes: Read-only CLI output token compressor
pkgshare_order: 120
pkgshare_assets: "`skills/squeez/`, `apm/squeez/{apm.yml,skills/}`, `plugins/artagon-squeez/`"
pkgshare_activation: "`aitools-skills sync --tap artagon/aitools --formula squeez` or `apm install`"
---

# `squeez` (`artagon/aitools/squeez`)

Source Rust build patching conservative defaults (`auto_compress_md=false`, `persona=off`, `wrap_bash=false`) and blocking `squeez update`

```sh
brew install artagon/aitools/squeez
```
