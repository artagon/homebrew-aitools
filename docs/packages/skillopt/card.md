---
name: skillopt
kind: formula
domain: skills-personas-design
sub_domain: Skill Lifecycle
order: 50
upstream_label: microsoft/SkillOpt
upstream_url: https://github.com/microsoft/SkillOpt
license: MIT
binaries: "`skillopt-{train,eval,sleep}`, `skillopt-sleep-mcp`, `pkgshare/{plugins,configs}`"
mcp_order: 280
mcp_transport: stdio
mcp_entrypoint: "`\"$PREFIX/opt/skillopt/bin/skillopt-sleep-mcp\"`"
mcp_notes: "Defaults working repo to caller `cwd` (`SKILLOPT_SLEEP_REPO` overrides)"
pkgshare_order: 170
pkgshare_assets: "`plugins/{claude-code,codex,copilot}`, `configs/`"
pkgshare_activation: Symlink plugin or reference sample configs
---

# `skillopt` (`artagon/aitools/skillopt`)

Source `uv` Python `3.13` build; `skillopt-sleep` defaults to `--backend mock` (zero API spend) and human review before `adopt`

```sh
brew install artagon/aitools/skillopt
```
