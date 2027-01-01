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
      url "https://github.com/githubnext/projections/releases/download/v0.15.0/projections-cli-aarch64-apple-darwin.tar.xz"
      sha256 "cf1a48897c668d2617c65503da9f7a3a701b779855a4a9140e2d125608872ac0"
    end
    on_intel do
      url "https://github.com/githubnext/projections/releases/download/v0.15.0/projections-cli-x86_64-apple-darwin.tar.xz"
      sha256 "b55400d0f54622e14d42c75c5860d31686fd981f6babae925e851089cfc8ea2b"
    end
  end

  on_linux do
    on_arm do
      url "https://github.com/githubnext/projections/releases/download/v0.15.0/projections-cli-aarch64-unknown-linux-musl.tar.xz"
      sha256 "088d3394c495627413dff41288dded791ab71ff64cf01daf44cbf2940f3889b5"
    end
    on_intel do
      url "https://github.com/githubnext/projections/releases/download/v0.15.0/projections-cli-x86_64-unknown-linux-musl.tar.xz"
      sha256 "131d496c824e060a58eaedbafecf6ed0149def02c6768ea560a724c617e99acb"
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
