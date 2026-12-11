# Headroom by Kyle Zantos

Headroom shows AI subscription limits and optional API spend in the macOS menu bar. It requires Apple silicon and macOS 15 or later. [Upstream documentation](https://github.com/kylezantos/headroom/tree/v1.8.5)

```sh
brew install --cask artagon/aitools/headroom-zantos
brew upgrade --cask artagon/aitools/headroom-zantos
```

Homebrew installs `Headroom.app` and sets Sparkle preferences in the `com.kylezantos.headroom` domain. Automatic checks, automatic installs, and Sparkle profile reporting are off by default. Use Homebrew to upgrade the app.

- `HOMEBREW_HEADROOM_ZANTOS_AUTO_UPDATES=1` enables automatic Sparkle checks.
- `HOMEBREW_HEADROOM_ZANTOS_SKIP_DEFAULTS=1` skips preference writes.
- `HOMEBREW_AITOOLS_AUTO_UPDATES` and `HOMEBREW_AITOOLS_SKIP_DEFAULTS` apply when the corresponding cask flag is unset or blank.

Headroom reads subscription usage through the providers’ official signed-in CLIs. API spend tracking and iCloud sync to the companion app are optional. The upstream app has no analytics or telemetry. [Upstream usage and privacy details](https://github.com/kylezantos/headroom/blob/v1.8.5/README.md#how-it-reads-your-usage)
