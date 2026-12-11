cask "headroom-zantos" do
  version "1.8.5,52"
  sha256 "4527d5b3780f9d509062b9bf1edb384502e8d3f737d2b4257657059f89fd1f45"

  url "https://github.com/kylezantos/headroom-downloads/releases/download/headroom-#{version.csv.first}-#{version.csv.second}/Headroom-#{version.csv.first}-#{version.csv.second}.dmg"
  name "Headroom by Kyle Zantos"
  desc "Menu bar monitor for AI usage limits and API spend"
  homepage "https://headroom.zantos.co/"

  livecheck do
    url "https://headroom.zantos.co/appcast.xml"
    strategy :sparkle
  end

  depends_on arch: :arm64
  depends_on macos: :sequoia

  app "Headroom.app"

  postflight_steps do
    run "/bin/bash",
        args:           [
          "-euo", "pipefail", "-c",
          <<~'SH',
            rc=0

            env_bool() {
              local raw="${1:-}"
              raw="${raw#"${raw%%[![:space:]]*}"}"
              raw="${raw%"${raw##*[![:space:]]}"}"
              if [ -z "${raw}" ]; then
                raw="${2:-}"
                raw="${raw#"${raw%%[![:space:]]*}"}"
                raw="${raw%"${raw##*[![:space:]]}"}"
              fi
              case "${raw}" in
                1|[Tt][Rr][Uu][Ee]|[Yy][Ee][Ss]|[Oo][Nn]) return 0 ;;
                ''|0|[Ff][Aa][Ll][Ss][Ee]|[Nn][Oo]|[Oo][Ff][Ff]) return 1 ;;
                *)
                  printf 'warning: ignoring invalid boolean flag value; failing closed\n' >&2
                  return 1
                  ;;
              esac
            }

            write_bool() {
              if ! /usr/bin/defaults write com.kylezantos.headroom "${1}" -bool "${2}"; then
                printf 'warning: defaults write com.kylezantos.headroom %s failed\n' "${1}" >&2
                rc=1
              fi
            }

            if env_bool "${HOMEBREW_HEADROOM_ZANTOS_SKIP_DEFAULTS:-}" "${HOMEBREW_AITOOLS_SKIP_DEFAULTS:-}"; then
              exit 0
            fi

            if env_bool "${HOMEBREW_HEADROOM_ZANTOS_AUTO_UPDATES:-}" "${HOMEBREW_AITOOLS_AUTO_UPDATES:-}"; then
              write_bool SUEnableAutomaticChecks true
            else
              write_bool SUEnableAutomaticChecks false
              write_bool SUAutomaticallyUpdate false
              write_bool SUSendProfileInfo false
              write_bool SUHasLaunchedBefore true
            fi

            exit "${rc}"
          SH
          "_"
        ],
        writable_paths: ["Library/Preferences"],
        writable_base:  :home,
        must_succeed:   false
  end

  uninstall quit: "com.kylezantos.headroom"

  zap trash: "~/Library/Preferences/com.kylezantos.headroom.plist"

  caveats <<~EOS
    This cask disables Sparkle automatic update checks, installs, and profile
    reporting by default. Upgrade with:
      brew upgrade --cask artagon/aitools/headroom-zantos

    Set HOMEBREW_HEADROOM_ZANTOS_AUTO_UPDATES=1 to allow Sparkle update checks
    or HOMEBREW_HEADROOM_ZANTOS_SKIP_DEFAULTS=1 to leave preferences as they are.
    The corresponding HOMEBREW_AITOOLS_* flags apply when the per-cask flags
    are unset or blank.
  EOS
end
