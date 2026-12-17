---
name: openviking
kind: formula
domain: memory-documents-compression
sub_domain: Agent Memory
order: 40
upstream_label: volcengine/OpenViking
upstream_url: https://github.com/volcengine/OpenViking
license: AGPL-3.0-only
binaries: "`openviking`, `ov`, `openviking-server`, `openviking-gateway`, `pkgshare/{agent-plugins,skills,plugins,examples}`"
guide: docs/packages/openviking/AGENTS.md
pkgshare_order: 370
pkgshare_assets: "`agent-plugins/`, `skills/` (8 skills), `plugins/{claude-code,codex,opencode,agent-hook}`, `examples/`, `.{claude-plugin,agents}/`"
pkgshare_activation: "The Claude Code and Codex paths both point to `plugins/agent-hook`. Register it once per client."
---

# `openviking` (`artagon/aitools/openviking`)

`uv` Python `3.13` install of official `cp310-abi3` native wheel (Rust `ov`/`ragfs` + C++ SIMD vectordb + Web Studio SPA, `preserve_rpath`, `conflicts_with "ov"`); wraps server/gateway to bind `127.0.0.1`, disables OTel/telemetry (`OTEL_SDK_DISABLED=true`, `DO_NOT_TRACK=1`), ships a [local Ollama template](AGENTS.md#local-model-configuration), and blocks top-level `update`/`self-update`/`upgrade` (`exit 2`)

```sh
brew install artagon/aitools/openviking
```
