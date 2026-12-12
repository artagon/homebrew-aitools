class Meme < Formula
  desc "Local Markdown retrieval CLI and MCP server ported from QMD"
  homepage "https://github.com/qntx/meme"
  url "https://github.com/qntx/meme/releases/download/v1.0.0/meme-1.0.0-aarch64-apple-darwin.tar.gz"
  sha256 "800a3e98f9e3970087fa0fba567efad78ace4d46e552562239b6750d23a35fba"
  license any_of: ["MIT", "Apache-2.0"]

  livecheck do
    url :homepage
    strategy :github_latest
  end

  bottle do
    root_url "https://github.com/artagon/homebrew-aitools/releases/download/meme-1.0.0"
    sha256 cellar: :any_skip_relocation, arm64_tahoe:  "98a78960d467817952a6629cda92f0518aad3283de99ee8dcac39e7bda878526"
    sha256 cellar: :any_skip_relocation, arm64_linux:  "0c01048dc327b3cc8e4fbf383bcce527a930cea2695a834a13057e2d0e83b507"
    sha256 cellar: :any_skip_relocation, x86_64_linux: "02c878ef833b76cdc32c48911f447cd0bc2e4ea6793df4ddd5d94c92fe8c2a6b"
  end

  on_macos do
    depends_on arch: :arm64
  end

  on_linux do
    on_arm do
      url "https://github.com/qntx/meme/releases/download/v1.0.0/meme-1.0.0-aarch64-unknown-linux-gnu.tar.gz"
      sha256 "c6a2b565ed1b4bb989a271797c051fd8e1cd16cbd1d2010fe076ab87becfd31a"
    end
    on_intel do
      url "https://github.com/qntx/meme/releases/download/v1.0.0/meme-1.0.0-x86_64-unknown-linux-gnu.tar.gz"
      sha256 "dd77c09d781d9256ac3016b244aba0677fbb975f27c9b58d4d485c9e22e23ca6"
    end
  end

  def install
    bin.install "meme"
    prefix.install "LICENSE-MIT", "LICENSE-APACHE", "LICENSE-UPSTREAM"
  end

  def caveats
    <<~EOS
      Run #{opt_bin}/meme mcp for stdio MCP. Meme uses its own index.
      Vector and hybrid retrieval can download models on first use.
      Linux releases require glibc 2.39.

      Upgrade with:
        brew upgrade artagon/aitools/meme
    EOS
  end

  test do
    assert_match version.to_s, shell_output("#{bin}/meme --version")
    assert_match "--http", shell_output("#{bin}/meme mcp --help")
  end
end
