class Grooveseek < Formula
  desc "Local hybrid search and MCP for mixed document collections"
  homepage "https://github.com/alphabet-h/grooveseek"
  url "https://github.com/alphabet-h/grooveseek/releases/download/v1.24.3/grooveseek-aarch64-apple-darwin.tar.xz"
  sha256 "b83ce8921f670c07c5fce4223544e5966519261b4ccf5cda3217ba28a0699577"
  license any_of: ["MIT", "Apache-2.0"]

  livecheck do
    url :homepage
    strategy :github_latest
  end

  on_macos do
    depends_on arch: :arm64
  end

  on_linux do
    depends_on "patchelf" => :build
    depends_on "openssl@3"
    on_arm do
      url "https://github.com/alphabet-h/grooveseek/releases/download/v1.24.3/grooveseek-aarch64-unknown-linux-gnu.tar.xz"
      sha256 "b97a33c9c91c10e2693a824e4573cca4024f24a5f6752095db23ba3bf46faa1f"
    end
    on_intel do
      url "https://github.com/alphabet-h/grooveseek/releases/download/v1.24.3/grooveseek-x86_64-unknown-linux-gnu.tar.xz"
      sha256 "f03e9494a0f62c2926c3b905ed415497827cd5e1cce0508dff75e2eb6b73b8fa"
    end
  end

  def install
    bin.install "groove"
    system "patchelf", "--add-rpath", formula_opt_lib("openssl@3"), bin/"groove" if OS.linux?
    prefix.install "LICENSE-MIT", "LICENSE-APACHE", "THIRD-PARTY-LICENSES.md"
  end

  def caveats
    <<~EOS
      Run #{opt_bin}/groove serve --kb-path <path> for stdio MCP.
      The HTTP listener defaults to 127.0.0.1.
      The default embedding model downloads on first server use.
      Linux releases require glibc 2.39 and OpenSSL 3.

      Upgrade with:
        brew upgrade artagon/aitools/grooveseek
    EOS
  end

  test do
    assert_match version.to_s, shell_output("#{bin}/groove --version")
    assert_match "--kb-path", shell_output("#{bin}/groove serve --help")
  end
end
