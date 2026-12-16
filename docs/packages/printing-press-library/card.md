---
name: printing-press-library
kind: formula
domain: skills-personas-design
sub_domain: CLI Catalog
order: 100
upstream_label: mvanhorn/printing-press-library
upstream_url: https://github.com/mvanhorn/printing-press-library
license: MIT
binaries: "`printing-press-library`, `pkgshare/skills/printing-press-library/SKILL.md`"
guide: docs/packages/printing-press-library/AGENTS.md
pkgshare_order: 300
pkgshare_assets: "`skills/printing-press-library/SKILL.md`"
pkgshare_activation: "Symlink or `agentsync` / `skillfile`"
---

# `printing-press-library` (`artagon/aitools/printing-press-library`)

Official npm tarball build pruning foreign `prebuilds/*` + SHA-256-pinned passive discovery skill; exports `DO_NOT_TRACK=1` and `DISABLE_TELEMETRY=1`; catalog CLI installs remain strictly opt-in (`--bin-dir`, `--cli-only`, `--skill-only`)

```sh
brew install artagon/aitools/printing-press-library
```
