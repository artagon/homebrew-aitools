class JavaIndex < Formula
  desc "Shared Java code index with LSP and MCP servers"
  homepage "https://github.com/slgobinath/java-index"
  url "https://github.com/slgobinath/java-index/releases/download/v0.1.4/java-index-0.1.4-macos-arm64.tar.gz"
  sha256 "17645982ad4b141e10cce6dc2637d75bb769d41de99c1172c62626973383288b"
  license "Apache-2.0"

  livecheck do
    url :homepage
    strategy :github_latest
  end

  bottle do
    root_url "https://github.com/artagon/homebrew-aitools/releases/download/java-index-0.1.4"
    sha256 cellar: :any_skip_relocation, arm64_tahoe:  "861d69279190aa7473243051f520c943f665505e5e3a19087046b4d78dba5765"
    sha256 cellar: :any,                 arm64_linux:  "26857d1a7e7a1779cd3f88ddb6c46750b0b8eae22953daa954bd8fe9657b5b68"
    sha256 cellar: :any,                 x86_64_linux: "91ad5622b21cf5e439797c145554533b35964996af696f9e3085d241af6805be"
  end

  depends_on "openjdk"

  on_macos do
    depends_on arch: :arm64
  end

  on_linux do
    depends_on "patchelf" => :build
    depends_on "zlib-ng-compat"
    on_arm do
      url "https://github.com/slgobinath/java-index/releases/download/v0.1.4/java-index-0.1.4-linux-arm64.tar.gz"
      sha256 "0fd38d3ad6aaded503d4c0290651a19e0ee1587b8fa86936f165383ef99ea2aa"
    end
    on_intel do
      url "https://github.com/slgobinath/java-index/releases/download/v0.1.4/java-index-0.1.4-linux-x64.tar.gz"
      sha256 "2f17ba5a859a51acf32afa73214019abbe6252c234668cada559bf7d91c7c454"
    end
  end

  def install
    libexec.install "bin", "lib"
    chmod 0755, libexec/"bin/jindex"
    system "patchelf", "--add-rpath", formula_opt_lib("zlib-ng-compat"), libexec/"bin/jindex" if OS.linux?
    java = formula_opt_bin("openjdk")/"java"
    (bin/"jindex").write_env_script opt_libexec/"bin/jindex", JINDEX_JAVA: "${JINDEX_JAVA:-#{java}}"
    (bin/"java-index").write_env_script java, %Q(-jar "#{opt_libexec}/lib/java-index.jar"), {}
    prefix.install "LICENSE", "NOTICE", "licenses"
  end

  def caveats
    <<~EOS
      Run #{opt_bin}/jindex lsp for stdio LSP. Run #{opt_bin}/jindex
      mcp --root <path> for stdio MCP. Both can share an index via a Unix socket.
      Run #{opt_bin}/java-index lsp --no-daemon for a dedicated LSP process.

      Upgrade with:
        brew upgrade artagon/aitools/java-index
    EOS
  end

  test do
    assert_match version.to_s, shell_output("#{bin}/jindex --version")
    assert_match version.to_s, shell_output("#{bin}/java-index --version")
  end
end
