---
name: diagram-design
kind: formula
domain: skills-personas-design
sub_domain: Design Intel
order: 90
upstream_label: cathrynlavery/diagram-design
upstream_url: https://github.com/cathrynlavery/diagram-design
license: MIT
binaries: "`diagram-design` (`self-check`, `--list`, `--apm-path`), `pkgshare/{skills,apm/diagram-design,commands,prompts,.{claude,codex,factory,qoder}-plugin}`"
guide: docs/packages/diagram-design/AGENTS.md
pkgshare_order: 330
pkgshare_assets: "`skills/diagram-design/`, `commands/`, `prompts/`, `.{claude,codex,factory,qoder}-plugin/`, `apm/diagram-design/{apm.yml,skills/}`"
pkgshare_activation: "`aitools-skills sync --formula diagram-design`, `apm install -g \"$(diagram-design --apm-path)\"`, or `claude --plugin-dir \"$(diagram-design --path)\"`"
---

# `diagram-design` (`artagon/aitools/diagram-design`)

Commit-pinned archive across 54 HTML/SVG diagram types using Homebrew Python `3.13` stdlib (`--offline` enforces system-font-only checks); exports `DO_NOT_TRACK=1`/`PYTHONDONTWRITEBYTECODE=1`, blocks `update`/`self-update`/`upgrade` (`exit 2`), and stages both native plugins and a symlink-free native OpenAPM package passively

```sh
brew install artagon/aitools/diagram-design
```
