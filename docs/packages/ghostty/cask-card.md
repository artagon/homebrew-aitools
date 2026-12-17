---
name: ghostty
kind: cask
domain: macos-desktop-casks
sub_domain: "Terminal & Automation"
order: 10
upstream_label: ghostty-org/ghostty
upstream_url: https://github.com/ghostty-org/ghostty
license: MIT
binaries: "`Ghostty.app` (`1.4.0`, macOS 13+), `ghostty(1)`/`ghostty(5)`, `bash`/`zsh`/`fish` completions"
---

# `ghostty` (`--cask artagon/aitools/ghostty`)

SHA-256-pinned universal `.dmg` (`conflicts_with cask: "ghostty@tip"`); `postflight_steps` disables Sparkle auto-updates (`SUEnableAutomaticChecks`/`SUAutomaticallyUpdate`/`SUSendProfileInfo = false`); never edits `~/.config/ghostty` or shell profiles

```sh
brew install --cask artagon/aitools/ghostty
```
