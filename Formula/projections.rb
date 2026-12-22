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
      url "https://github.com/githubnext/projections/releases/download/v0.11.0/projections-cli-aarch64-apple-darwin.tar.xz"
      sha256 "cac8945b3ed171eaf5eade3af9131e804c0c2dda85c43df340c3cbceb4ddddc3"
    end
    on_intel do
      url "https://github.com/githubnext/projections/releases/download/v0.11.0/projections-cli-x86_64-apple-darwin.tar.xz"
      sha256 "5e7631e19be007e4fd808c3b5f3d5f70a116a8491dbfb6e99e96be1eb685201c"
    end
  end

  on_linux do
    on_arm do
      url "https://github.com/githubnext/projections/releases/download/v0.11.0/projections-cli-aarch64-unknown-linux-musl.tar.xz"
      sha256 "588e84217505d6a34473c1df0c7ac030e3a9e460183db0c2de0f1388573f39a6"
    end
    on_intel do
      url "https://github.com/githubnext/projections/releases/download/v0.11.0/projections-cli-x86_64-unknown-linux-musl.tar.xz"
      sha256 "b08206ffdbfa1bc8a52a9ba57428f165750c2a25963ee48f15b47c016f2bbc39"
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
