---
name: lean-probe
kind: formula
domain: language-servers-formal
sub_domain: Lean 4 Proof MCP
order: 120
upstream_label: epfl-lara/LeanProbe
upstream_url: https://github.com/epfl-lara/LeanProbe
license: MIT
binaries: "`lean-probe` CLI + `lean-probe mcp` + `pkgshare/skills/lean-probe/SKILL.md`"
guide: docs/packages/lean-probe/AGENTS.md
mcp_order: 230
mcp_transport: stdio
mcp_entrypoint: "`\"$PREFIX/opt/lean-probe/bin/lean-probe\" mcp`"
mcp_notes: "Offline-first warm Lean 4 REPL feedback (`LEAN_PROBE_ALLOW_REPL_DOWNLOAD=0`, `LEAN_PROBE_AUTO_BUILD=0`); requires `elan-init` and pre-staged local REPL unless opted in"
pkgshare_order: 40
pkgshare_assets: "`skills/lean-probe/SKILL.md`"
pkgshare_activation: "`lean-probe install-skill --print` or symlink from `share/lean-probe/skills/lean-probe`"
---

# `lean-probe` (`artagon/aitools/lean-probe`)

Source `uv` Python `3.13` build (`preserve_rpath`); fail-closed offline REPL start (`LEAN_PROBE_ALLOW_REPL_DOWNLOAD=0`, `LEAN_PROBE_AUTO_BUILD=0`), side-effect-free `LeanInteract` import (`stderr` Rich logs), `ELAN_GITHUB_TOKEN_SOURCE=none`, loopback-only `--host` & self-updater blocks (`exit 2`); see [agent guide](AGENTS.md)

```sh
brew install artagon/aitools/lean-probe
```
