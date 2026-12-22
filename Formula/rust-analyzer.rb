class RustAnalyzer < Formula
  desc "Rust language server for Cargo projects"
  homepage "https://github.com/rust-lang/rust-analyzer"
  license any_of: ["MIT", "Apache-2.0"]

  livecheck do
    url :homepage
    regex(/^(\d{4}-\d{2}-\d{2})$/i)
    strategy :git
  end

  bottle do
    root_url "https://github.com/artagon/homebrew-aitools/releases/download/rust-analyzer-2026-12-07"
    sha256 cellar: :any_skip_relocation, arm64_tahoe:  "ac6dc6aeec48dbf1224891a32ea386c57269a3a7da0b4b8a026635388751ef25"
    sha256 cellar: :any_skip_relocation, arm64_linux:  "d12434b5a10703a4cdb34997b54c1bcdb3bf9f8cc02317b066ea9d64ac3e3783"
    sha256 cellar: :any_skip_relocation, x86_64_linux: "e02fcef9356eb6e082ce3ec2123c0889d29d0ff5489e3ac463b92a15d2aaa035"
  end

  on_macos do
    depends_on macos: :sequoia
    on_arm do
      url "https://github.com/rust-lang/rust-analyzer/releases/download/2026-12-21/rust-analyzer-aarch64-apple-darwin.gz"
      version "2026-12-21"
      sha256 "eb71f5344cb3ab3c91ebd392390388d829c82fe2629a421871cc7247534aad7d"
    end
    on_intel do
      url "https://github.com/rust-lang/rust-analyzer/releases/download/2026-12-21/rust-analyzer-x86_64-apple-darwin.gz"
      version "2026-12-21"
      sha256 "fab6a5fbfcfd6acfd5367de920f25b2cc48a2be6fb20eb3e6a15afdd1db04bd1"
    end
  end

  on_linux do
    on_arm do
      url "https://github.com/rust-lang/rust-analyzer/releases/download/2026-12-21/rust-analyzer-aarch64-unknown-linux-gnu.gz"
      version "2026-12-21"
      sha256 "4f541d0f7a0d2960bceb84429d4bf572ae50bc5aca9dc05034cb5529e3ab257d"
    end
    on_intel do
      url "https://github.com/rust-lang/rust-analyzer/releases/download/2026-12-21/rust-analyzer-x86_64-unknown-linux-gnu.gz"
      version "2026-12-21"
      sha256 "bd94a6cf8f3487179a19b5d3f398670ea21054b0e27c75ca69fae6f2dbd6c84c"
    end
  end

  resource "LICENSE-MIT" do
    url "https://raw.githubusercontent.com/rust-lang/rust-analyzer/2026-12-21/LICENSE-MIT"
    sha256 "23f18e03dc49df91622fe2a76176497404e46ced8a715d9d2b67a7446571cca3"
  end

  resource "LICENSE-APACHE" do
    url "https://raw.githubusercontent.com/rust-lang/rust-analyzer/2026-12-21/LICENSE-APACHE"
    sha256 "62c7a1e35f56406896d7aa7ca52d0cc0d272ac022b5d2796e7d6905db8a3636a"
  end

  def install
    libexec.install Dir["rust-analyzer-*"].fetch(0) => "rust-analyzer"
    chmod 0755, libexec/"rust-analyzer"
    bin.install_symlink libexec/"rust-analyzer"
    resource("LICENSE-MIT").stage { prefix.install "LICENSE-MIT" }
    resource("LICENSE-APACHE").stage { prefix.install "LICENSE-APACHE" }
  end

  def caveats
    <<~EOS
      Run #{opt_bin}/rust-analyzer for stdio LSP. Install the rust-src component
      in each Rust toolchain the server analyzes.

      Upgrade with:
        brew upgrade artagon/aitools/rust-analyzer
    EOS
  end

  test do
    assert_match(/^rust-analyzer \d+\.\d+\.\d+-standalone/, shell_output("#{bin}/rust-analyzer --version"))
  end
end
