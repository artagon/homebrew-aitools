---
name: kache
kind: formula
domain: governance-hooks-build
sub_domain: "Build & Perf"
order: 60
upstream_label: kunobi-ninja/kache
upstream_url: https://github.com/kunobi-ninja/kache
license: Apache-2.0
binaries: "`kache`, `kache-engine`, completions, `libexec/shims`, `pkgshare/{schemas,examples}`"
---

# `kache` (`artagon/aitools/kache`)

Source Rust build (`cargo install --locked`, `RUSTC_WRAPPER=""`); local store + Unix socket daemon (`daemon.sock`) with no remote cache, planner, or telemetry configured; `kache update` exits `2`

```sh
brew install artagon/aitools/kache
```
