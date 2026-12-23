class Projections < Formula
  desc "Compare codebase structure across Git revisions"
  homepage "https://github.com/githubnext/projections"
  license "MIT"

  livecheck do
    url :homepage
    strategy :github_latest
  end

  bottle do
    root_url "https://github.com/artagon/homebrew-aitools/releases/download/projections-0.5.0"
    sha256 cellar: :any_skip_relocation, arm64_tahoe:  "76a16cd9c9ceb2f2834446f0a0aeb55a287f03020c8f16b5da7a715316715401"
    sha256 cellar: :any_skip_relocation, arm64_linux:  "0b78161e48f644a2ada69470eb8ff9cd701cf6f63cdefc0e51364fc88230e16e"
    sha256 cellar: :any_skip_relocation, x86_64_linux: "d19bf52eedb81d04ee00120f958e400ed21b2624174c58ff115b4f5bd5520888"
  end

  on_macos do
    on_arm do
      url "https://github.com/githubnext/projections/releases/download/v0.12.0/projections-cli-aarch64-apple-darwin.tar.xz"
      sha256 "93f32f51ed8295112543295f62fbb55046e26adc24734b146f61aecc5c9647f4"
    end
    on_intel do
      url "https://github.com/githubnext/projections/releases/download/v0.12.0/projections-cli-x86_64-apple-darwin.tar.xz"
      sha256 "c68e5edec4aae7855f432661dc5f87866494a4c3e4c7b2fb9073eb2d5de4a489"
    end
  end

  on_linux do
    on_arm do
      url "https://github.com/githubnext/projections/releases/download/v0.12.0/projections-cli-aarch64-unknown-linux-musl.tar.xz"
      sha256 "5fdc65898733fc941c93980802408b60dac2ea702268ab9a1d8ccd1623bd9af9"
    end
    on_intel do
      url "https://github.com/githubnext/projections/releases/download/v0.12.0/projections-cli-x86_64-unknown-linux-musl.tar.xz"
      sha256 "0f13ea0167390c4c73a08cfb1aad9aaad750ae8eb42069210ac5c20ad603d100"
    end
  end

  def install
    bin.install "projections"
    prefix.install "LICENSE"
  end

  def caveats
    <<~EOS
      Run #{opt_bin}/projections -C <repo> mcp --no-cache for stdio MCP.
      The optional local viewer listens on 127.0.0.1.
      --trust allows repository code to run. Inspect extractors before enabling it.

      Upgrade with:
        brew upgrade artagon/aitools/projections
    EOS
  end

  test do
    assert_match version.to_s, shell_output("#{bin}/projections --version")
    assert_match "repository-map", shell_output("#{bin}/projections extractor list")
  end
end
