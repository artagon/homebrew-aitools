class RsGopls < Formula
  desc "Rust language server for navigating and editing Go"
  homepage "https://github.com/o0olele/rs-gopls"
  url "https://github.com/o0olele/rs-gopls/archive/refs/tags/v0.1.1.tar.gz"
  sha256 "1abe48489e041b4401c5642c32a04bcb5e6eb6d1caa65e75da3c5c67bf47aa67"
  license any_of: ["MIT", "Apache-2.0"]

  livecheck do
    url :stable
    strategy :github_latest
  end

  bottle do
    root_url "https://github.com/artagon/homebrew-aitools/releases/download/rs-gopls-0.1.1"
    sha256 cellar: :any_skip_relocation, arm64_tahoe:  "473336f77f5455fb96ce7f3f38c9674999f329336addd5c44ff6e6b999beb087"
    sha256 cellar: :any,                 arm64_linux:  "f46bf4c3b117d64aeed3560a7140746b19f0a51c9f96cc290fe667d3d25759ac"
    sha256 cellar: :any,                 x86_64_linux: "0079397ea9aaf1aeb72f206e94198f669e86668fc3a42458061fdca807f3c6c4"
  end

  depends_on "rust" => :build
  depends_on "go"

  def install
    system "cargo", "install", *std_cargo_args
  end

  def caveats
    <<~EOS
      Run #{opt_bin}/rs-gopls as a stdio language server for Go.

      Upgrade with:
        brew upgrade artagon/aitools/rs-gopls
    EOS
  end

  test do
    assert_match version.to_s, shell_output("#{bin}/rs-gopls version")
  end
end
