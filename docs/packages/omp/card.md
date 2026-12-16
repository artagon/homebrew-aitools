---
name: omp
kind: formula
domain: coding-agents-companions
sub_domain: Coding Agents
order: 20
upstream_label: can1357/oh-my-pi
upstream_url: https://github.com/can1357/oh-my-pi
license: MIT
binaries: "`omp`, completions, `pkgshare/examples/subscription-only/{models.yml,config.yml}`"
---

# `omp` (`artagon/aitools/omp`)

SHA-256-pinned binary + tag `LICENSE`; injects `homebrew-policy.yml` (`checkUpdate: false`, `update.auto: false`, `otlpExportEnabled: false`), disables OTel/AutoQA/Spotlight, scrubs ambient `*_API_KEY`, and blocks `omp update`, `--api-key`, and `--include-env` (`exit 2`) unless `OMP_ALLOW_API_KEYS=1`

```sh
brew install artagon/aitools/omp
```
