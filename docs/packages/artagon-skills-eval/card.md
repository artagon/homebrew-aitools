---
name: artagon-skills-eval
kind: formula
domain: evaluation-observability
sub_domain: Evaluation
order: 10
upstream_label: artagon/artagon-skills-eval
upstream_url: https://github.com/artagon/artagon-skills-eval
license: MIT
binaries: "`harness-eval`, `skill-eval`, `skill-lint`, `skillopt-runner`, `harness-eval-nix-check`, `NOTICE`, `pkgshare/{skills,apm/artagon-skills-eval,schemas}`"
guide: docs/packages/artagon-skills-eval/AGENTS.md
pkgshare_order: 150
pkgshare_assets: "`skills/harness-eval{,-author,-trace}`, `apm/artagon-skills-eval/{apm.yml,skills/}`, `schemas/`"
pkgshare_activation: "`aitools-skills sync --tap artagon/aitools --formula artagon-skills-eval`, `apm install`, or native CLI plugin install from `artagon/artagon-skills-eval`"
---

# `artagon-skills-eval` (`artagon/aitools/artagon-skills-eval`)

Source `uv` Python `3.13` workspace wheel bundle (`waza` + `skillspec` adapters, `preserve_rpath`); subscription-only `skill-eval` default, loopback-default OTLP export, `DO_NOT_TRACK=1`/`PYTHONNOUSERSITE=1`/`PYTHONUTF8=1`, blocks `update`/`self-update`/`upgrade` (`exit 2`, stopping scan at `--`), stages passive skills and clean OpenAPM package; see [agent guide](AGENTS.md)

```sh
brew install artagon/aitools/artagon-skills-eval
```
