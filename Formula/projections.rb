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
      url "https://github.com/githubnext/projections/releases/download/v0.13.0/projections-cli-aarch64-apple-darwin.tar.xz"
      sha256 "fa3f1212b243a0dfbcb88345f9b2be25267140a98c1afce322647ac255adecf5"
    end
    on_intel do
      url "https://github.com/githubnext/projections/releases/download/v0.13.0/projections-cli-x86_64-apple-darwin.tar.xz"
      sha256 "ac940d5408c2bd8adf0a3a10757644e7b44a349e126e2b47773f86b73ecd8f9f"
    end
  end

  on_linux do
    on_arm do
      url "https://github.com/githubnext/projections/releases/download/v0.13.0/projections-cli-aarch64-unknown-linux-musl.tar.xz"
      sha256 "e2e2045eaf4d032dd65bd354886186a1c0ba5afc8182d66f2a09bfe3f8b38672"
    end
    on_intel do
      url "https://github.com/githubnext/projections/releases/download/v0.13.0/projections-cli-x86_64-unknown-linux-musl.tar.xz"
      sha256 "116cc60db0ba78955a2d063527b7f87d08c27c86c72edcd0c90ba262f3601c76"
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
