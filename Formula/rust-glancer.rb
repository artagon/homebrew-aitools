class RustGlancer < Formula
  desc "Rust language server with a disk-backed semantic index"
  homepage "https://github.com/rust-glancer/rust-glancer"
  license any_of: ["MIT", "Apache-2.0"]

  livecheck do
    url :homepage
    strategy :github_latest
  end

  on_macos do
    on_arm do
      url "https://github.com/rust-glancer/rust-glancer/releases/download/v0.5.3/rust-glancer-aarch64-apple-darwin.tar.gz"
      sha256 "f78965aeed1ec2449107b8e3040546e0388edac114db1e56bafdbd9c91aeee04"
    end
    on_intel do
      url "https://github.com/rust-glancer/rust-glancer/releases/download/v0.5.3/rust-glancer-x86_64-apple-darwin.tar.gz"
      sha256 "b6db15cb29270af69243fe188349c14ed7bcba1cc5b3fa35aedf6e327f93a0d1"
    end
  end

  on_linux do
    on_arm do
      url "https://github.com/rust-glancer/rust-glancer/releases/download/v0.5.3/rust-glancer-aarch64-unknown-linux-gnu.tar.gz"
      sha256 "f639d14ea04f6f269c6acc72635cc71d9a57e41562e6e7fc08e527d39877e9fd"
    end
    on_intel do
      url "https://github.com/rust-glancer/rust-glancer/releases/download/v0.5.3/rust-glancer-x86_64-unknown-linux-gnu.tar.gz"
      sha256 "9b17cbfec5143d36540339d6dfcfaf935ae4b061fa4ecdcc6188f1f0db1633d9"
    end
  end

  def install
    bin.install "rust-glancer"
    prefix.install "LICENSE-MIT", "LICENSE-APACHE"
  end

  def caveats
    <<~EOS
      Run #{opt_bin}/rust-glancer lsp for stdio LSP. Install rust-src for
      the Rust toolchain the project uses.

      Upgrade with:
        brew upgrade artagon/aitools/rust-glancer
    EOS
  end

  test do
    assert_match version.to_s, shell_output("#{bin}/rust-glancer --version")
    assert_match "Usage:", shell_output("#{bin}/rust-glancer lsp --help")
  end
end
