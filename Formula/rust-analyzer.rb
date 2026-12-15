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
      url "https://github.com/rust-lang/rust-analyzer/releases/download/2026-12-14/rust-analyzer-aarch64-apple-darwin.gz"
      version "2026-12-14"
      sha256 "ee92f8dc78d46b0e8929d18da8184f40f6e839c009a7bc1b64a3d4ad00ee9e4f"
    end
    on_intel do
      url "https://github.com/rust-lang/rust-analyzer/releases/download/2026-12-14/rust-analyzer-x86_64-apple-darwin.gz"
      version "2026-12-14"
      sha256 "558f50537c3852ca9f911c08fbc9252def05aedfa45f9c0ad641e93b4eab04db"
    end
  end

  on_linux do
    on_arm do
      url "https://github.com/rust-lang/rust-analyzer/releases/download/2026-12-14/rust-analyzer-aarch64-unknown-linux-gnu.gz"
      version "2026-12-14"
      sha256 "f09f3e77c07f928b9dc8d56589fb33104f8fe0a4c2a7ea8cf3984d33f3f34058"
    end
    on_intel do
      url "https://github.com/rust-lang/rust-analyzer/releases/download/2026-12-14/rust-analyzer-x86_64-unknown-linux-gnu.gz"
      version "2026-12-14"
      sha256 "44c2436c03cc11c5d937bcb6724f7af28ee82912bc8dfd40d93d552b4f683584"
    end
  end

  resource "LICENSE-MIT" do
    url "https://raw.githubusercontent.com/rust-lang/rust-analyzer/2026-12-14/LICENSE-MIT"
    sha256 "23f18e03dc49df91622fe2a76176497404e46ced8a715d9d2b67a7446571cca3"
  end

  resource "LICENSE-APACHE" do
    url "https://raw.githubusercontent.com/rust-lang/rust-analyzer/2026-12-14/LICENSE-APACHE"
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
