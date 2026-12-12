class Pyrefly < Formula
  desc "Python type checker and stdio language server"
  homepage "https://github.com/pyrefly-org/pyrefly"
  license "MIT"

  livecheck do
    url :homepage
    strategy :github_latest
  end

  bottle do
    root_url "https://github.com/artagon/homebrew-aitools/releases/download/pyrefly-1.5.3"
    sha256 cellar: :any_skip_relocation, arm64_tahoe:  "43248ace44e5dc3e6b5125ed0affe3fcbaf67c80db30fc49d8e24072a7589ad9"
    sha256 cellar: :any_skip_relocation, arm64_linux:  "e67fb8f5ccba09b90bba503f17216e5ae2a691699052c3d76806f7f755e48232"
    sha256 cellar: :any_skip_relocation, x86_64_linux: "073db4a39c2f0a0290c199b8735c3d5e2e664b8ca1e5c6f37b890479ec067c21"
  end

  on_macos do
    on_arm do
      url "https://github.com/pyrefly-org/pyrefly/releases/download/1.5.3/pyrefly-macos-arm64.tar.gz"
      sha256 "2b56872d1041d012c9cb996559035c2a33a7a08b9667e8ac456c552b385b490f"
    end
    on_intel do
      url "https://github.com/pyrefly-org/pyrefly/releases/download/1.5.3/pyrefly-macos-x86_64.tar.gz"
      sha256 "7063d85e94203a1469f00fbcd2b2f8a6843eefffc11245e3a529a9a84017b00a"
    end
  end

  on_linux do
    on_arm do
      url "https://github.com/pyrefly-org/pyrefly/releases/download/1.5.3/pyrefly-linux-arm64.tar.gz"
      sha256 "935e4189a97ae137746fe92c4e60099a4cc3dd3c09aa4a6bb4e1ac3a48c64d2b"
    end
    on_intel do
      url "https://github.com/pyrefly-org/pyrefly/releases/download/1.5.3/pyrefly-linux-x86_64.tar.gz"
      sha256 "249cd42414923d4bf3df7db7f2f1d6bb7b2fd4d101389a1bf50844b10bd21f4f"
    end
  end

  resource "LICENSE" do
    url "https://raw.githubusercontent.com/pyrefly-org/pyrefly/1.5.3/LICENSE"
    sha256 "da6d3703ed11cbe42bd212c725957c98da23cbff1998c05fa4b3d976d1a58e93"
  end

  def install
    bin.install "pyrefly"
    resource("LICENSE").stage { prefix.install "LICENSE" }
  end

  def caveats
    <<~EOS
      Run #{opt_bin}/pyrefly lsp for stdio LSP.

      Upgrade with:
        brew upgrade artagon/aitools/pyrefly
    EOS
  end

  test do
    assert_match version.to_s, shell_output("#{bin}/pyrefly --version")
    assert_match "Usage:", shell_output("#{bin}/pyrefly lsp --help")
  end
end
