---
name: agency-agents
kind: cask
domain: macos-desktop-casks
sub_domain: "Desktop Agents & Design"
order: 50
upstream_label: msitarzewski/agency-agents-app
upstream_url: https://github.com/msitarzewski/agency-agents-app
license: MIT
binaries: "`Agency Agents.app` (`0.3.3`, Apple Silicon & Intel, macOS 13+)"
guide: docs/packages/agency-agents/AGENTS.md
---

# `agency-agents` (`--cask artagon/aitools/agency-agents`)

Signed & notarized dual-arch Tauri `.dmg`; omits `auto_updates true`; upstream ships with `updateAutoCheck: false` and zero telemetry/crash reporting (no macOS `UserDefaults` keys); never edits `~/.claude*`, `~/.codex*`, or `~/.config/*`

```sh
brew install --cask artagon/aitools/agency-agents
```
