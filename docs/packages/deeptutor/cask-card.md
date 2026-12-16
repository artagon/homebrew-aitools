---
name: deeptutor
kind: cask
domain: macos-desktop-casks
sub_domain: "Desktop Agents & Design"
order: 60
upstream_label: HKUDS/DeepTutor
upstream_url: https://github.com/HKUDS/DeepTutor
license: Apache-2.0
binaries: "`Open DeepTutor.app` (`1.7.6`, Apple Silicon & Intel, macOS 13+)"
guide: docs/packages/deeptutor/AGENTS.md
---

# `deeptutor` (`--cask artagon/aitools/deeptutor`)

Signed & notarized dual-arch Electron `.dmg` bundling an Ed25519-signed local Python/Node runtime bound to `127.0.0.1` (`NEXT_TELEMETRY_DISABLED=1`); omits `auto_updates true`; no automatic update discovery or app telemetry; never edits agent dotfiles

```sh
brew install --cask artagon/aitools/deeptutor
```
