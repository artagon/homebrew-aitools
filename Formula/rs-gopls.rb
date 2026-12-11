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
