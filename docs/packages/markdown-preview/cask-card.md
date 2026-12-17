---
name: markdown-preview
kind: cask
domain: macos-desktop-casks
sub_domain: "AI Usage & Docs"
order: 40
upstream_label: pluk-inc/markdown-preview
upstream_url: https://github.com/pluk-inc/markdown-preview
license: MIT
binaries: "`Markdown Preview.app` (macOS 15+), `mdp`, `md-preview`, `markdown-preview`"
---

# `markdown-preview` (`--cask artagon/aitools/markdown-preview`)

SHA-256-pinned `.dmg` depending on `duti`; `postflight_steps` disables Sparkle auto-updates, PostHog usage analytics, and Sentry crash reports on `sh.pluk.md-preview`, and registers `net.daringfireball.markdown` via `duti` once (skipped when already set or when `CI` is truthy); overridable via `HOMEBREW_MARKDOWN_PREVIEW_*` / `HOMEBREW_AITOOLS_*`

```sh
brew install --cask artagon/aitools/markdown-preview
```
