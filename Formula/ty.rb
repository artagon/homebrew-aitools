class Ty < Formula
  desc "Python type checker and stdio language server"
  homepage "https://github.com/astral-sh/ty"
  license "MIT"

  livecheck do
    url :homepage
    strategy :github_latest
  end

  bottle do
    root_url "https://github.com/artagon/homebrew-aitools/releases/download/ty-1.4.0"
    sha256 cellar: :any_skip_relocation, arm64_tahoe:  "09c3a60ac799392932b089c7c4d607fc41fd00048117324846a61ce5ade06acd"
    sha256 cellar: :any_skip_relocation, arm64_linux:  "bdb61881841a0a1f2809f5957368a21b569feac59f40f08b7735782de36dd088"
    sha256 cellar: :any_skip_relocation, x86_64_linux: "61a3af437c37b00fe24f299876012f050f09a1bdd4e295485ce138b656964713"
  end

  on_macos do
    on_arm do
      url "https://github.com/astral-sh/ty/releases/download/1.5.0/ty-aarch64-apple-darwin.tar.gz"
      sha256 "96d7d389ffea673a1e5e2c4123a47eb59ea5726af0ffa120f9f7e3925afc2d0b"
    end
    on_intel do
      url "https://github.com/astral-sh/ty/releases/download/1.5.0/ty-x86_64-apple-darwin.tar.gz"
      sha256 "64919a4531c11e0af258d966fd0f87cb8e9db60d708885be50be695f2dce80ca"
    end
  end

  on_linux do
    on_arm do
      url "https://github.com/astral-sh/ty/releases/download/1.5.0/ty-aarch64-unknown-linux-gnu.tar.gz"
      sha256 "c36bc9968dcc9dd8788bd220eef0b3d988e9e160cb4326ef43fb2796466eddd2"
    end
    on_intel do
      url "https://github.com/astral-sh/ty/releases/download/1.5.0/ty-x86_64-unknown-linux-gnu.tar.gz"
      sha256 "de0fbbcdecc1de7c6afc6f27719e342786113836ee1dc493c998b5a311e95e2e"
    end
  end

  resource "LICENSE" do
    url "https://raw.githubusercontent.com/astral-sh/ty/1.5.0/LICENSE"
    sha256 "860e3d7a86b84e6a7012c7a635fc64df475cebc6cce34dfeb73a5982ec58176c"
  end

  def install
    libexec.install "ty"
    chmod 0755, libexec/"ty"
    (bin/"ty").write_env_script opt_libexec/"ty", TY_UV: "${TY_UV:-off}"
    resource("LICENSE").stage { prefix.install "LICENSE" }
  end

  def caveats
    <<~EOS
      Run #{opt_bin}/ty server for stdio LSP. The wrapper defaults to
      TY_UV=off so project analysis can use an existing environment.

      Upgrade with:
        brew upgrade artagon/aitools/ty
    EOS
  end

  test do
    assert_match version.to_s, shell_output("#{bin}/ty --version")
    (testpath/"sample.py").write "name: str = 'notes'\n"
    system bin/"ty", "check", "sample.py"
  end
end
