class AstBro < Formula
  desc "Code navigation, structural rewrites, and hybrid search CLI and MCP server"
  homepage "https://github.com/aeroxy/ast-bro"
  url "https://github.com/aeroxy/ast-bro/archive/refs/tags/4.10.0.tar.gz"
  sha256 "0010aad2ce6dd0e40df7dc4f227d6257e1d6c0606e5b76b501ecdf4a20475b65"
  license "MIT"

  livecheck do
    url :stable
    strategy :github_latest
  end

  bottle do
    root_url "https://github.com/artagon/homebrew-aitools/releases/download/ast-bro-4.10.0"
    sha256 cellar: :any_skip_relocation, arm64_tahoe:  "1e9b398b962546090975bca1244098adad29abbc60e7b2b9b3770df3fa98122d"
    sha256 cellar: :any,                 arm64_linux:  "2b5b75290bc596c7d1b0ba898bddb7f7eeaff37ee201c6dbb4990ec7a9513d61"
    sha256 cellar: :any,                 x86_64_linux: "066392f4a9778387602b7db4a3cddb68d5c6ea712f72ce366d7cc26e224a7f9a"
  end

  depends_on "rust" => :build

  def install
    system "cargo", "install", *std_cargo_args(root: libexec), "--bin", "ast-bro"
    chmod 0755, libexec/"bin/ast-bro"
    (bin/"ast-bro").write_env_script opt_libexec/"bin/ast-bro", AST_BRO_TLS_STRICT: "1"
  end

  def caveats
    <<~EOS
      Run #{opt_bin}/ast-bro mcp for stdio MCP. Pattern rewrites use the
      bundled ast-grep grammar. Semantic search may fetch its model on first
      use. The wrapper requires TLS certificate verification for downloads.

      Upgrade with:
        brew upgrade artagon/aitools/ast-bro
    EOS
  end

  test do
    assert_match version.to_s, shell_output("#{bin}/ast-bro --version")
    source = "console.log('sample');\n"
    (testpath/"sample.js").write source
    preview = shell_output("#{bin}/ast-bro run --lang javascript --pattern 'console.log($A)' " \
                           "--rewrite 'console.info($A)' sample.js")
    assert_match "console.info('sample')", preview
    assert_equal source, (testpath/"sample.js").read

    requests = <<~JSON
      {"jsonrpc":"2.0","id":1,"method":"initialize","params":{"protocolVersion":"2025-06-18","capabilities":{},"clientInfo":{"name":"homebrew","version":"1"}}}
      {"jsonrpc":"2.0","method":"notifications/initialized"}
      {"jsonrpc":"2.0","id":2,"method":"tools/list"}
    JSON
    output = pipe_output("#{bin}/ast-bro mcp", requests, 0)
    assert_match '"run"', output
    assert_match '"write"', output
  end
end
