---
name: open-design
kind: cask
domain: macos-desktop-casks
sub_domain: "Desktop Agents & Design"
order: 70
upstream_label: nexu-io/open-design
upstream_url: https://github.com/nexu-io/open-design
license: Apache-2.0
binaries: "`Open Design.app` (`0.27.4`, Apple Silicon & Intel, macOS 12+), hardened `open-design` launcher"
guide: docs/packages/open-design/AGENTS.md
---

# `open-design` (`--cask artagon/aitools/open-design`)

Signed & notarized dual-arch Electron `.dmg`; omits `auto_updates true`; installs hardened `open-design` CLI launcher (`OD_UPDATE_ENABLED=0`, `OD_UPDATE_AUTO_CHECK=0`, `OD_UPDATE_AUTO_DOWNLOAD=0`, `DO_NOT_TRACK=1`) and documents upstream's first-run analytics opt-out (`PRIVACY.md`); never edits agent dotfiles

```sh
brew install --cask artagon/aitools/open-design
```
