---
name: minijinja-cli
kind: formula
domain: governance-hooks-build
sub_domain: Templating
order: 40
upstream_label: mitsuhiko/minijinja
upstream_url: https://github.com/mitsuhiko/minijinja
license: Apache-2.0
binaries: "`minijinja-cli`, `man1/minijinja-cli.1`, `bash`/`zsh`/`fish`/`pwsh` completions, `pkgshare/{skills/minijinja-cli,apm/minijinja-cli,plugins/artagon-minijinja}`"
pkgshare_order: 50
pkgshare_assets: "`skills/minijinja-cli/SKILL.md`, `apm/minijinja-cli/{apm.yml,skills/}`, `plugins/artagon-minijinja/` (passive shared plugin)"
pkgshare_activation: "`aitools-skills sync --tap artagon/aitools --formula minijinja-cli`, `apm install`, or symlink"
---

# `minijinja-cli` (`artagon/aitools/minijinja-cli`)

Source Rust build (`cargo install --locked`, `ASSET_OUT_DIR`); pure offline Jinja2 CLI renderer & expression evaluator with `--no-include`/`--safe-path`/`--fuel` sandboxing

```sh
brew install artagon/aitools/minijinja-cli
```
