class RustGlancer < Formula
  desc "Rust language server with a disk-backed semantic index"
  homepage "https://github.com/rust-glancer/rust-glancer"
  license any_of: ["MIT", "Apache-2.0"]

  livecheck do
    url :homepage
    strategy :github_latest
  end

  bottle do
    root_url "https://github.com/artagon/homebrew-aitools/releases/download/rust-glancer-0.5.3"
    sha256 cellar: :any_skip_relocation, arm64_tahoe:  "c4857cca6ecb865ddf51db0de85bbcc3f5533c695cd3e40c7af7101a2f69dd35"
    sha256 cellar: :any_skip_relocation, arm64_linux:  "e2061dc604593903bdada64088dc17164855e1b913ad8b23dedc348306c26be8"
    sha256 cellar: :any_skip_relocation, x86_64_linux: "99bc7e48476ca581285b105e7993020b0e5adf33ff8041b51f99c403e9220269"
  end

  on_macos do
    on_arm do
      url "https://github.com/rust-glancer/rust-glancer/releases/download/v0.6.0/rust-glancer-aarch64-apple-darwin.tar.gz"
      sha256 "7b1c239b0bd0e08397147308bd5857e39b38b836bcdf2ba90e2e89caffd9460d"
    end
    on_intel do
      url "https://github.com/rust-glancer/rust-glancer/releases/download/v0.6.0/rust-glancer-x86_64-apple-darwin.tar.gz"
      sha256 "50be2be9e2853083b846692bc390b3e0a640501862142260f86931c9684006f3"
    end
  end

  on_linux do
    on_arm do
      url "https://github.com/rust-glancer/rust-glancer/releases/download/v0.6.0/rust-glancer-aarch64-unknown-linux-gnu.tar.gz"
      sha256 "510a6bcae20f49d39ecf0ea57a69d28384932e6fd4106f3585fcce78cdbca19d"
    end
    on_intel do
      url "https://github.com/rust-glancer/rust-glancer/releases/download/v0.6.0/rust-glancer-x86_64-unknown-linux-gnu.tar.gz"
      sha256 "5127f2471a513e75ee31fc377029537d35a85d86e6c954e94395618caaa57c44"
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
