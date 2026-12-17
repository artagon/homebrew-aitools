---
name: langfuse-cli
kind: formula
domain: evaluation-observability
sub_domain: Observability
order: 50
upstream_label: langfuse/langfuse-cli
upstream_url: https://github.com/langfuse/langfuse-cli
license: MIT
binaries: "`langfuse` (`api`, `skills`), `pkgshare/skills`"
pkgshare_order: 200
pkgshare_assets: "`skills/{langfuse,migrate-to-langfuse}`"
pkgshare_activation: "`langfuse skills` or symlink from `share/langfuse-cli/skills`"
---

# `langfuse-cli` (`artagon/aitools/langfuse-cli`)

Source `bun` build targeting Homebrew `node`; patches `DEFAULT_HOST` from `cloud.langfuse.com` to `http://127.0.0.1:3000`

```sh
brew install artagon/aitools/langfuse-cli
```
