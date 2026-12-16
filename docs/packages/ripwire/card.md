---
name: ripwire
kind: formula
domain: code-search-ast-editing
sub_domain: "Code Graphs & Review"
order: 30
upstream_label: redhat-et/ripwire
upstream_url: https://github.com/redhat-et/ripwire
license: Apache-2.0
binaries: "`ripwire`, `ripwire-agent-install`, `pkgshare/{skills,apm/ripwire,hooks}`"
mcp_order: 60
mcp_transport: stdio
mcp_entrypoint: "`\"$PREFIX/opt/ripwire/bin/ripwire\" --mcp`"
mcp_notes: "Read-only call-graph & symbol queries"
pkgshare_order: 10
pkgshare_assets: "`skills/ripwire-*`, `apm/ripwire/{apm.yml,skills/}`, `hooks/*`"
pkgshare_activation: "`ripwire-agent-install --claude --codex --agy --opencode --gemini --qwen`, `aitools-skills sync --tap artagon/aitools --formula ripwire`, or `apm install`"
---

# `ripwire` (`artagon/aitools/ripwire`)

Source CMake/C++23 build with Valhalla `parser.c` + Java query patch; opt-in skill/hook installer (`--hook` required for config edits)

```sh
brew install artagon/aitools/ripwire
```
