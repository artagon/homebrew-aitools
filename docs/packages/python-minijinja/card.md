---
name: python-minijinja
kind: formula
domain: governance-hooks-build
sub_domain: Templating
order: 50
upstream_label: mitsuhiko/minijinja
upstream_url: https://github.com/mitsuhiko/minijinja
license: Apache-2.0
binaries: "`minijinja` Python 3 (`3.13`–`3.15`) ABI3 wheels + `pkgshare/{skills/minijinja-python,apm/python-minijinja,plugins/artagon-minijinja}`"
pkgshare_order: 60
pkgshare_assets: "`skills/minijinja-python/SKILL.md`, `apm/python-minijinja/{apm.yml,skills/}`, `plugins/artagon-minijinja/` (passive shared plugin)"
pkgshare_activation: "`aitools-skills sync --tap artagon/aitools --formula python-minijinja`, `apm install`, or symlink"
---

# `python-minijinja` (`artagon/aitools/python-minijinja`)

Offline `maturin` + `cargo fetch --locked` PEP 517 build across Homebrew Pythons; zero runtime network/telemetry deps and deterministic `fuel` + `load_from_path` sandboxing

```sh
brew install artagon/aitools/python-minijinja
```
