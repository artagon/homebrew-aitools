---
name: worktrunk
kind: formula
domain: orchestration-messaging-workspaces
sub_domain: Workspaces
order: 90
upstream_label: max-sixty/worktrunk
upstream_url: https://github.com/max-sixty/worktrunk
license: Apache-2.0 OR MIT
binaries: "`wt`, shell completions, `pkgshare/{skills,plugins,examples}`"
pkgshare_order: 280
pkgshare_assets: "`skills/{worktrunk,wt-switch-create}`, `plugins/{worktrunk,worktrunk-markers}`, `plugins/worktrunk/hooks.json`, `examples/`"
pkgshare_activation: "Symlink from `share/worktrunk/skills` or opt in with `wt config plugins <agent> install` (`claude`, `codex`, `antigravity`, `opencode`, `pi`, `omp`)"
---

# `worktrunk` (`artagon/aitools/worktrunk`)

Source Rust build (`cargo fetch` + `deny_network_access!`, `conflicts_with "wiredtiger"`); local-first Git worktree CLI with zero telemetry or startup update checks, opt-in shell integration (`wt config shell install`), and opt-in `[commit.generation]`

```sh
brew install artagon/aitools/worktrunk
```
