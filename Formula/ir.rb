class Ir < Formula
  desc "Local Markdown search with BM25, vector retrieval, and MCP"
  homepage "https://github.com/vlwkaos/ir"
  url "https://github.com/vlwkaos/ir/archive/refs/tags/v0.19.3.tar.gz"
  sha256 "3b2a445492b79e851767937c2147d0ba3d6cab1da52c29e7344485caf78a01b1"
  license "MIT"

  livecheck do
    url :stable
    strategy :github_latest
  end

  depends_on "cmake" => :build
  depends_on "rust" => :build

  def install
    inreplace "src/mcp.rs", "0.0.0.0:{port}", "127.0.0.1:{port}"
    ENV["CMAKE_DISABLE_FIND_PACKAGE_OpenSSL"] = "TRUE"
    features = OS.mac? ? "llama-metal" : "llama-openmp"
    system "cargo", "install", *std_cargo_args, "--no-default-features", "--features", features
  end

  def caveats
    <<~EOS
      Use #{opt_bin}/ir mcp for stdio MCP. The HTTP transport binds to loopback.
      Use ir update to refresh the keyword index. Run ir sync to refresh
      embeddings as well. Semantic search can fetch models on first use.
      Set IR_CONFIG_DIR to keep a separate pilot index.

      Upgrade with:
        brew upgrade artagon/aitools/ir
    EOS
  end

  test do
    ENV["IR_CONFIG_DIR"] = (testpath/"ir-state").to_s
    (testpath/"notes").mkpath
    (testpath/"notes/cache.md").write "# Cache invalidation\n\nUse a bounded cache.\n"
    system bin/"ir", "collection", "add", "notes", testpath/"notes"
    system bin/"ir", "update", "notes"
    output = shell_output("#{bin}/ir search invalidation --mode bm25 -c notes --json")
    assert_match "cache.md", output
  end
end
