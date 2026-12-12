class RustFsMcp < Formula
  desc "Local filesystem MCP server with ast-grep pattern replacement"
  homepage "https://github.com/jungho-dev/rust-fs-mcp"
  url "https://github.com/jungho-dev/rust-fs-mcp/archive/refs/tags/v0.4.8.tar.gz"
  sha256 "f8894d0766912893a9c3635818bb90764bba98970ebcebabbfce9729e042ef72"
  license "Apache-2.0"

  livecheck do
    url :stable
    strategy :github_latest
  end

  bottle do
    root_url "https://github.com/artagon/homebrew-aitools/releases/download/rust-fs-mcp-0.4.8"
    sha256 cellar: :any_skip_relocation, arm64_tahoe:  "ef48101291c3f8c1a2ba7ccb174a85255c2d50bf1305f6e587f4ec11606a9d1a"
    sha256 cellar: :any,                 arm64_linux:  "31589ae3e9232ac18ddc867fa9962f7dff0690a98ec919d65879ccf299eb7595"
    sha256 cellar: :any,                 x86_64_linux: "07343dff51a719ba3c6ea98fad88a5ead0abc2cf80e1000d566e6c794679ff74"
  end

  depends_on "rust" => :build
  depends_on "artagon/aitools/ast-grep-valhalla"

  def install
    system "cargo", "install", *std_cargo_args(root: libexec)
    chmod 0755, libexec/"bin/rust-fs-mcp"

    ast_grep = formula_opt_bin("artagon/aitools/ast-grep-valhalla")/"ast-grep"
    (bin/"rust-fs-mcp").write_env_script opt_libexec/"bin/rust-fs-mcp",
                                        RUST_FS_MCP_AST_GREP: "${RUST_FS_MCP_AST_GREP:-#{ast_grep}}"
  end

  def caveats
    <<~EOS
      Run #{opt_bin}/rust-fs-mcp as a stdio MCP server. It follows the process's
      filesystem permissions. For AST edits, use file-replace in ast mode
      with dryRun: true to preview and expectedReplacements to check counts.
      The wrapper selects ast-grep-valhalla unless RUST_FS_MCP_AST_GREP is set.

      Upgrade with:
        brew upgrade artagon/aitools/rust-fs-mcp
    EOS
  end

  test do
    ENV["RUST_FS_MCP_CONFIG"] = "none"
    file = testpath/"Shapes.java"
    source = "value record Point(int x, int y) {}\n"
    file.write source
    requests = <<~JSON
      {"jsonrpc":"2.0","id":1,"method":"initialize","params":{"protocolVersion":"2025-06-18","capabilities":{},"clientInfo":{"name":"homebrew","version":"1"}}}
      {"jsonrpc":"2.0","method":"notifications/initialized"}
      {"jsonrpc":"2.0","id":2,"method":"tools/list"}
    JSON
    item = {
      file_path: file.to_s, mode: "ast", lang: "java", pattern: "value record $NAME($$$ARGS) {}",
      replacement: "value record Renamed($$$ARGS) {}", expectedReplacements: 1, dryRun: true
    }
    params = { name: "file-replace", arguments: { items: [item] } }
    call = { jsonrpc: "2.0", id: 3, method: "tools/call", params: }
    output = pipe_output(bin/"rust-fs-mcp", requests + call.to_json + "\n", 0)
    assert_match "file-replace", output
    assert_match "expectedReplacements", output
    assert_match "+value record Renamed(int x, int y) {}", output
    assert_equal source, file.read
  end
end
