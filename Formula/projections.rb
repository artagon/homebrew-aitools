class Projections < Formula
  desc "Compare codebase structure across Git revisions"
  homepage "https://github.com/githubnext/projections"
  license "MIT"

  livecheck do
    url :homepage
    strategy :github_latest
  end

  bottle do
    root_url "https://github.com/artagon/homebrew-aitools/releases/download/projections-0.4.0"
    sha256 cellar: :any_skip_relocation, arm64_tahoe:  "2cc22670781198285b7d08d2daee1aaaf1a24bd0ddf7d36d65d9fc5d3a1cbe7b"
    sha256 cellar: :any_skip_relocation, arm64_linux:  "b82d57ab60cd6f2246aeab123531df534d940c0cb4cf0fd2c43f47d9538f81a0"
    sha256 cellar: :any_skip_relocation, x86_64_linux: "c089933f4d23aef1c9998bd8b3e7fbeef5b6b078465159229790fed693e2bbad"
  end

  on_macos do
    on_arm do
      url "https://github.com/githubnext/projections/releases/download/v0.5.0/projections-cli-aarch64-apple-darwin.tar.xz"
      sha256 "a5260d0236523d22c0746bb6154cf8affcab4d2d3eb322b31da37cf7cb173592"
    end
    on_intel do
      url "https://github.com/githubnext/projections/releases/download/v0.5.0/projections-cli-x86_64-apple-darwin.tar.xz"
      sha256 "45bb5f9a2d017a3e814dfbfd4e3e1d2c9f6d0e4dd5b5430d775dff20dc09e4ab"
    end
  end

  on_linux do
    on_arm do
      url "https://github.com/githubnext/projections/releases/download/v0.5.0/projections-cli-aarch64-unknown-linux-musl.tar.xz"
      sha256 "68ab1577d21d66de3b8595a3c05ff04344908966e93004615bf16a9f2d777a2a"
    end
    on_intel do
      url "https://github.com/githubnext/projections/releases/download/v0.5.0/projections-cli-x86_64-unknown-linux-musl.tar.xz"
      sha256 "8956174cbc748556e7567ace484b48b1d524e62e7f826e7e5cd5090e27f20856"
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
