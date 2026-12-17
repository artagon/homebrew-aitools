---
name: pi-agent-rust
kind: formula
domain: coding-agents-companions
sub_domain: Coding Agents
order: 30
upstream_label: Dicklesworthstone/pi_agent_rust
upstream_url: https://github.com/Dicklesworthstone/pi_agent_rust
license: ":cannot_represent — MIT + Rider"
binaries: "`pi`, `rpi`, completions, `LICENSE`, `pkgshare/{skills/pi-agent-rust,examples/subscription-only}`"
pkgshare_order: 180
pkgshare_assets: "`skills/pi-agent-rust`, `examples/subscription-only/`"
pkgshare_activation: "Symlink from `share/pi-agent-rust/skills`"
---

# `pi-agent-rust` (`artagon/aitools/pi-agent-rust`)

SHA-256-pinned archive + full custom `LICENSE` (`conflicts_with "cln", "pi-coding-agent"`); exports `PI_SKIP_VERSION_CHECK=1` and `DO_NOT_TRACK=true`, scrubs ambient `*_API_KEY`, and blocks `self-update` and `--api-key` (`exit 2`) unless `PI_ALLOW_API_KEYS=1`

```sh
brew install artagon/aitools/pi-agent-rust
```
