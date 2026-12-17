---
name: deeptutor
kind: formula
domain: coding-agents-companions
sub_domain: AI Companion
order: 40
upstream_label: HKUDS/DeepTutor
upstream_url: https://github.com/HKUDS/DeepTutor
license: Apache-2.0
binaries: "`deeptutor`, `THIRD_PARTY_NOTICES.md`, `pkgshare/{skills,apm}`"
guide: docs/packages/deeptutor/AGENTS.md
pkgshare_order: 360
pkgshare_assets: "`skills/deeptutor-cli/SKILL.md`, `apm/deeptutor/{apm.yml,skills/}`"
pkgshare_activation: "`aitools-skills sync --formula deeptutor`, `apm install -g \"$(brew --prefix artagon/aitools/deeptutor)/share/deeptutor/apm/deeptutor\"`, or symlink"
---

# `deeptutor` (`artagon/aitools/deeptutor`)

Source `uv` Python `3.13` core wheel (`preserve_rpath`, zero ML/Node bloat); patches `serve`/`launcher` from `0.0.0.0` to `127.0.0.1`, disables `version_check_enabled` and `detect_installation()` auto-updates, exports `DO_NOT_TRACK=1`/`NEXT_TELEMETRY_DISABLED=1`, blocks `update`/`self-update`/`upgrade` (`exit 2`), and stages `SKILL.md` + OpenAPM package passively

```sh
brew install artagon/aitools/deeptutor
```
