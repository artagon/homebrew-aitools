---
name: hammerspoon
kind: cask
domain: macos-desktop-casks
sub_domain: "Terminal & Automation"
order: 20
upstream_label: Hammerspoon/hammerspoon
upstream_url: https://github.com/Hammerspoon/hammerspoon
license: MIT
binaries: "`Hammerspoon.app` (`1.1.1`, macOS 13+), `hs` CLI (`Contents/Frameworks/hs/hs`)"
---

# `hammerspoon` (`--cask artagon/aitools/hammerspoon`)

SHA-256-pinned `.zip`; `postflight_steps` disables Sparkle auto-updates (`SUEnableAutomaticChecks`/`SUAutomaticallyUpdate`/`SUSendProfileInfo = false`); never edits `~/.hammerspoon`, coding-agent configs, or shell profiles

```sh
brew install --cask artagon/aitools/hammerspoon
```
