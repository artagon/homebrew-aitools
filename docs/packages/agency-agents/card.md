---
name: agency-agents
kind: formula
domain: skills-personas-design
sub_domain: Persona Catalog
order: 70
upstream_label: msitarzewski/agency-agents
upstream_url: https://github.com/msitarzewski/agency-agents
license: MIT
binaries: "`agency-agents`, `agency-agents-install`, `agency-agents-convert`, `pkgshare/` (18 divisions + manifests)"
guide: docs/packages/agency-agents/AGENTS.md
pkgshare_order: 310
pkgshare_assets: "`divisions.json`, `tools.json`, 18 persona divisions, `scripts/{install,convert}.sh`"
pkgshare_activation: "Opt-in `agency-agents-install --tool <tool> --division <div...> --dry-run`"
---

# `agency-agents` (`artagon/aitools/agency-agents`)

Commit-pinned catalog patching `convert.sh`/`install.sh` to cache conversions under `$XDG_CACHE_HOME` (`AGENCY_INTEGRATIONS_DIR`) instead of the read-only Cellar; exports `DO_NOT_TRACK=1`, blocks `update`/`self-update`/`upgrade` (`exit 2`), and never edits agent dotfiles on install

```sh
brew install artagon/aitools/agency-agents
```
