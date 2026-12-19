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
      url "https://github.com/githubnext/projections/releases/download/v0.9.0/projections-cli-aarch64-apple-darwin.tar.xz"
      sha256 "7bd41bd593b91ae018608e0b598e04a1bfc0fc23a094381b996427a36cc92332"
    end
    on_intel do
      url "https://github.com/githubnext/projections/releases/download/v0.9.0/projections-cli-x86_64-apple-darwin.tar.xz"
      sha256 "2ca0c9fe46ace0514d436a55b41c8aa8536ff36835d72dee00b1ae061eecd94b"
    end
  end

  on_linux do
    on_arm do
      url "https://github.com/githubnext/projections/releases/download/v0.9.0/projections-cli-aarch64-unknown-linux-musl.tar.xz"
      sha256 "46ec5b92f0ee713f107b560c6ab85fb9b15ec2e654cfa2d391de2ff4dae41dfd"
    end
    on_intel do
      url "https://github.com/githubnext/projections/releases/download/v0.9.0/projections-cli-x86_64-unknown-linux-musl.tar.xz"
      sha256 "d762d7266ba557735b43924e7d32fab530ea340bcb2da3fe30f04bc327dad51f"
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
