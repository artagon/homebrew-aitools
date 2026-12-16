---
name: aitools-skills
kind: formula
domain: skills-personas-design
sub_domain: Skill Lifecycle
order: 10
upstream_label: artagon/aitools-skills
upstream_url: https://github.com/artagon/aitools-skills
license: Apache-2.0
binaries: "`aitools-skills`, `brew-aitools-skills`, completions, `man1/aitools-skills*.1`"
---

# `aitools-skills` (`artagon/aitools/aitools-skills`)

Offline source Rust build (`cargo fetch` + `deny_network_access!`); discovers installed `artagon/aitools` formulae via `opt/*/INSTALL_RECEIPT.json`, supports native `opt_pkgshare` symlinks and optional OpenAPM (`apm`), fails closed on collisions/foreign links/remote deps under `--offline`, blocks `update`/`self-update`/`upgrade` (`exit 2`), and never mutates dotfiles on install

```sh
brew install artagon/aitools/aitools-skills
```
