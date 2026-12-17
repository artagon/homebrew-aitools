---
name: ui-ux-pro-max-cli
kind: formula
domain: skills-personas-design
sub_domain: Design Intel
order: 80
upstream_label: nextlevelbuilder/ui-ux-pro-max-skill
upstream_url: https://github.com/nextlevelbuilder/ui-ux-pro-max-skill
license: MIT
binaries: "`uipro`, `uipro-search`, `pkgshare/{skills,apm/ui-ux-pro-max-cli,skill.json}` (7 skills + OpenAPM)"
guide: docs/packages/ui-ux-pro-max-cli/AGENTS.md
pkgshare_order: 320
pkgshare_assets: "`skills/{ui-ux-pro-max,banner-design,brand,design,design-system,slides,ui-styling}`, `apm/ui-ux-pro-max-cli/{apm.yml,skills/}`"
pkgshare_activation: "`aitools-skills sync --formula ui-ux-pro-max-cli`, `apm install -g \"$(brew --prefix artagon/aitools/ui-ux-pro-max-cli)/share/ui-ux-pro-max-cli/apm/ui-ux-pro-max-cli\"`, or `uipro init --ai <agent>`"
---

# `ui-ux-pro-max-cli` (`artagon/aitools/ui-ux-pro-max-cli`)

Source `bun` bundle (`npm ci --omit=dev`) + stdlib Python `3.13` offline CSV search; exports `DO_NOT_TRACK=1`/`PYTHONDONTWRITEBYTECODE=1`, blocks `uipro update` (`exit 2`), and stages a symlink-free native OpenAPM package passively

```sh
brew install artagon/aitools/ui-ux-pro-max-cli
```
