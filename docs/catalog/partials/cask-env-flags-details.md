<details>
<summary><strong>Cask install environment flags (`HOMEBREW_*`)</strong></summary>

Homebrew filters all custom environment variables unless they start with `HOMEBREW_`. Per-cask flags override tap-wide `HOMEBREW_AITOOLS_*` flags; accepted values are `1`/`true`/`yes`/`on` (truthy) and `0`/`false`/`no`/`off` (falsy), and invalid values warn on stderr and fail closed (`false`). `agency-agents`, `deeptutor`, and `open-design` do not use macOS `UserDefaults` or `postflight_steps`, so these flags do not apply to them:

| Tap-Wide Flag | Per-Cask Flag (`<CASK>` = `GHOSTTY` \| `HAMMERSPOON` \| `HEADROOM_ZANTOS` \| `MARKDOWN_PREVIEW`) | Default | Effect |
| :--- | :--- | :--- | :--- |
| `HOMEBREW_AITOOLS_SKIP_DEFAULTS` | `HOMEBREW_<CASK>_SKIP_DEFAULTS` | `0` | Skip all `postflight_steps` `defaults` and `duti` writes |
| `HOMEBREW_AITOOLS_AUTO_UPDATES` | `HOMEBREW_<CASK>_AUTO_UPDATES` | `0` | Keep Sparkle automatic update checks enabled (`SUEnableAutomaticChecks=true`) |
| `HOMEBREW_AITOOLS_TELEMETRY` | `HOMEBREW_MARKDOWN_PREVIEW_TELEMETRY` | `0` | Keep PostHog usage analytics and Sentry crash reporting enabled |
| `HOMEBREW_AITOOLS_SET_DEFAULT` | `HOMEBREW_MARKDOWN_PREVIEW_SET_DEFAULT` | `1` (`0` when `CI` is truthy) | Register `sh.pluk.md-preview` as default handler for `net.daringfireball.markdown` via `duti` |

```sh
# Example: install markdown-preview without changing the default .md handler:
HOMEBREW_MARKDOWN_PREVIEW_SET_DEFAULT=0 \
  brew install --cask artagon/aitools/markdown-preview
```

</details>
