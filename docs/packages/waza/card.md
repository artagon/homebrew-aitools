---
name: waza
kind: formula
domain: evaluation-observability
sub_domain: Evaluation
order: 30
upstream_label: microsoft/waza
upstream_url: https://github.com/microsoft/waza
license: MIT
binaries: "`waza` + embedded SPA, completions, `pkgshare/skills`"
pkgshare_order: 160
pkgshare_assets: "`skills/{waza,waza-interactive}`"
pkgshare_activation: "Symlink or `agentsync` / `skillfile`"
---

# `waza` (`artagon/aitools/waza`)

Source Vite/React + Go build (`PLAYWRIGHT_SKIP_BROWSER_DOWNLOAD=1`); exports `WAZA_NO_UPDATE_CHECK=1` and blocks `waza update` (`exit 2`)

```sh
brew install artagon/aitools/waza
```
