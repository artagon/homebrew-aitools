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
      url "https://github.com/githubnext/projections/releases/download/v0.10.0/projections-cli-aarch64-apple-darwin.tar.xz"
      sha256 "2671e1ca115fcb9d1cba7ec709235ed1b823592c1e2203bb184ad8776f60e121"
    end
    on_intel do
      url "https://github.com/githubnext/projections/releases/download/v0.10.0/projections-cli-x86_64-apple-darwin.tar.xz"
      sha256 "6c5194a0e4b05cf95ea33be95c50f748e6e9d3a4a9c7e0dabdf3f439a83a7e97"
    end
  end

  on_linux do
    on_arm do
      url "https://github.com/githubnext/projections/releases/download/v0.10.0/projections-cli-aarch64-unknown-linux-musl.tar.xz"
      sha256 "85dcf5fae3da59395d21d66da1a505f3a40151cb8c599f4a79e81beafe1f8330"
    end
    on_intel do
      url "https://github.com/githubnext/projections/releases/download/v0.10.0/projections-cli-x86_64-unknown-linux-musl.tar.xz"
      sha256 "4516cb1c05f784ea8138258834275a91d387b5455b07d63c6c9de958e3bb13bc"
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
