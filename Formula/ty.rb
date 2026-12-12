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
      url "https://github.com/astral-sh/ty/releases/download/1.4.0/ty-aarch64-apple-darwin.tar.gz"
      sha256 "da95ca55f223889a881a1626369d627649fb89295bef5e9116ee866011f7e316"
    end
    on_intel do
      url "https://github.com/astral-sh/ty/releases/download/1.4.0/ty-x86_64-apple-darwin.tar.gz"
      sha256 "39d5c84b3e09f443fa3af7b2a5440d53169c40e13252fdbfd8fe8920031aad6b"
    end
  end

  on_linux do
    on_arm do
      url "https://github.com/astral-sh/ty/releases/download/1.4.0/ty-aarch64-unknown-linux-gnu.tar.gz"
      sha256 "b2185a4dff24defd8e21841d9767ccf6692649afcaaa5cc363c363cf7912de17"
    end
    on_intel do
      url "https://github.com/astral-sh/ty/releases/download/1.4.0/ty-x86_64-unknown-linux-gnu.tar.gz"
      sha256 "73f8cb4e670ea6467568dc3d2314b8180794b32fe8cfa61e983465df8598dc15"
    end
  end

  resource "LICENSE" do
    url "https://raw.githubusercontent.com/astral-sh/ty/1.4.0/LICENSE"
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
