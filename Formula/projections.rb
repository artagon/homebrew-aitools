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
      url "https://github.com/githubnext/projections/releases/download/v0.4.0/projections-cli-aarch64-apple-darwin.tar.xz"
      sha256 "934dacc35f2f1c36e30490e32e422034ff26f8b3b419e394ff4a0367c824dc6c"
    end
    on_intel do
      url "https://github.com/githubnext/projections/releases/download/v0.4.0/projections-cli-x86_64-apple-darwin.tar.xz"
      sha256 "b26257aec9303f82821561bf916a03027fa59b5c2e62223f29106fd027973fd5"
    end
  end

  on_linux do
    on_arm do
      url "https://github.com/githubnext/projections/releases/download/v0.4.0/projections-cli-aarch64-unknown-linux-musl.tar.xz"
      sha256 "7e1ef495a9799626da4c72f1d1ff4bbf3a6c51c7fb29a9d94165b0078d987fa1"
    end
    on_intel do
      url "https://github.com/githubnext/projections/releases/download/v0.4.0/projections-cli-x86_64-unknown-linux-musl.tar.xz"
      sha256 "bcec28c6533b8bb8a310656159d41acb6f41662b9173f55b9d144925d3b0d14c"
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
