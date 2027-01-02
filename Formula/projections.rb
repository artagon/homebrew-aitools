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
      url "https://github.com/githubnext/projections/releases/download/v0.16.0/projections-cli-aarch64-apple-darwin.tar.xz"
      sha256 "d7ff3bc23e7aba5b20549c8ac7f3d455b77da9a0e667af3b759e85367ac5437e"
    end
    on_intel do
      url "https://github.com/githubnext/projections/releases/download/v0.16.0/projections-cli-x86_64-apple-darwin.tar.xz"
      sha256 "34691e2085af20131ef29bf4acbfc5f9431a9dac55f858ec01f0e54bec5e21ba"
    end
  end

  on_linux do
    on_arm do
      url "https://github.com/githubnext/projections/releases/download/v0.16.0/projections-cli-aarch64-unknown-linux-musl.tar.xz"
      sha256 "ec31c1eccd9c252b23b511c22299c84f397a98c31e6bbbf1f21eef32dd4117d3"
    end
    on_intel do
      url "https://github.com/githubnext/projections/releases/download/v0.16.0/projections-cli-x86_64-unknown-linux-musl.tar.xz"
      sha256 "aa0684735d4c5cbea0f388348ded166bd133e7a2d7e950e21c005ac031181db8"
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
