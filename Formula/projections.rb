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
      url "https://github.com/githubnext/projections/releases/download/v0.8.0/projections-cli-aarch64-apple-darwin.tar.xz"
      sha256 "cee9fdb7c7271ec6529e40ff8c3598dd9176d3e8abba2fa9b9f0a7b7a1283d67"
    end
    on_intel do
      url "https://github.com/githubnext/projections/releases/download/v0.8.0/projections-cli-x86_64-apple-darwin.tar.xz"
      sha256 "3ed2ff6b8fb81fa62a620da26b14a3305b2bee2f09de2b9d858d6a9af82183d2"
    end
  end

  on_linux do
    on_arm do
      url "https://github.com/githubnext/projections/releases/download/v0.8.0/projections-cli-aarch64-unknown-linux-musl.tar.xz"
      sha256 "08ab92764a6a45af4ad238f82a619326a4be73864c5a034c8778116eda56b90a"
    end
    on_intel do
      url "https://github.com/githubnext/projections/releases/download/v0.8.0/projections-cli-x86_64-unknown-linux-musl.tar.xz"
      sha256 "099824effbc2ae8becec1f1e934c519703cc45a7b947dbfbd923d206a03c93d7"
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
