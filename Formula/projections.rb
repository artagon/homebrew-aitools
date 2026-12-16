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
      url "https://github.com/githubnext/projections/releases/download/v0.6.0/projections-cli-aarch64-apple-darwin.tar.xz"
      sha256 "3bf960da8fb4ae335f892707d2f60b59c555979d0612bd02668a94f118422ca2"
    end
    on_intel do
      url "https://github.com/githubnext/projections/releases/download/v0.6.0/projections-cli-x86_64-apple-darwin.tar.xz"
      sha256 "1a21d54dd99c07b8ae88c1a4733f293e1af71983074a707e3fba44d88d82bb4e"
    end
  end

  on_linux do
    on_arm do
      url "https://github.com/githubnext/projections/releases/download/v0.6.0/projections-cli-aarch64-unknown-linux-musl.tar.xz"
      sha256 "4a6f773a79adab5747ba1c84e3a9ddeb1e54f779b465d07d720f9dc94f36b4ae"
    end
    on_intel do
      url "https://github.com/githubnext/projections/releases/download/v0.6.0/projections-cli-x86_64-unknown-linux-musl.tar.xz"
      sha256 "05bfa3d9c7827dd68b06292c0b5a4874859c1ee8a2b56f0e091ce95e4aa05c00"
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
