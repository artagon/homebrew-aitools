---
name: agent-skills
kind: formula
domain: skills-personas-design
sub_domain: Skill Catalog
order: 60
upstream_label: addyosmani/agent-skills
upstream_url: https://github.com/addyosmani/agent-skills
license: MIT
binaries: "`addy-agent-skills`, `pkgshare/{skills,agents,references,commands,hooks,apm/agent-skills,.{claude,codex}-plugin}` (26 skills + OpenAPM)"
guide: docs/packages/agent-skills/AGENTS.md
pkgshare_order: 340
pkgshare_assets: "`skills/` (26 skills), `agents/`, `references/`, `commands/`, `hooks/`, `.{claude,codex}-plugin/`, `apm/agent-skills/{apm.yml,skills/}`"
pkgshare_activation: "`aitools-skills sync --formula agent-skills`, `apm install -g \"$(addy-agent-skills --apm-path)\"`, or `addy-agent-skills --list`"
---

# `agent-skills` (`artagon/aitools/agent-skills`)

Passively stages all 26 SDLC skills, 5 agent personas, 8 engineering guides, 10 commands, and a symlink-free native OpenAPM package (`pkgshare/apm/agent-skills/apm.yml`) without activating hooks or editing dotfiles

```sh
brew install artagon/aitools/agent-skills
```
