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
      url "https://github.com/githubnext/projections/releases/download/v0.7.0/projections-cli-aarch64-apple-darwin.tar.xz"
      sha256 "b4bfd2e3be453ee0e8e92eadab9c2d6f2c38862a29e5471e1149c1782e99ff78"
    end
    on_intel do
      url "https://github.com/githubnext/projections/releases/download/v0.7.0/projections-cli-x86_64-apple-darwin.tar.xz"
      sha256 "e340f7782726d7b42698eb84d32d1aa49777b8d30d77c409b4c42a40aac0b179"
    end
  end

  on_linux do
    on_arm do
      url "https://github.com/githubnext/projections/releases/download/v0.7.0/projections-cli-aarch64-unknown-linux-musl.tar.xz"
      sha256 "794639755bdfea42bfbb5327ce400bdf31f74091cecda2ab9400c0b8eaacaa46"
    end
    on_intel do
      url "https://github.com/githubnext/projections/releases/download/v0.7.0/projections-cli-x86_64-unknown-linux-musl.tar.xz"
      sha256 "ecc0166519ea7052e77a6c6793e15d7ebbfe9ade84a96a03b0a55baf64d7fac0"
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
