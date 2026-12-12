class AstGrepMcp < Formula
  desc "Local MCP server for ast-grep structural search and rewrites"
  homepage "https://github.com/spiritledsoftware/ast-grep-mcp"
  url "https://registry.npmjs.org/ast-grep-mcp/-/ast-grep-mcp-0.0.2.tgz"
  sha256 "734d81bad6b9f4e8df643bca7f854a9ea7587b66a0a9b531d64939aa478384d0"
  license "MIT"

  livecheck do
    url :stable
    strategy :npm
  end

  bottle do
    root_url "https://github.com/artagon/homebrew-aitools/releases/download/ast-grep-mcp-0.0.2"
    sha256 cellar: :any_skip_relocation, arm64_tahoe:  "f16ab5034997eac014a353574a4b6f52d11c705e03b84786088b08d151932970"
    sha256 cellar: :any_skip_relocation, arm64_linux:  "2d71c71b10fc14ead9929867b0a434bb9cb889bd7f495d5bc7c648839eee77c8"
    sha256 cellar: :any_skip_relocation, x86_64_linux: "03e7df0a6b2b0ca7b26ca5626d5c96e41e790e4b3947ed89795b86b4f9630806"
  end

  depends_on "artagon/aitools/ast-grep-valhalla"
  depends_on "node"

  def install
    node_bin = formula_opt_bin("node")
    ENV.prepend_path "PATH", node_bin

    # The tap supplies the native engine, including the Valhalla grammar.
    manifest = JSON.parse((buildpath/"package.json").read)
    manifest.fetch("dependencies").delete("@ast-grep/cli")
    (buildpath/"package.json").atomic_write "#{JSON.pretty_generate(manifest)}\n"
    system "npm", "install", *std_npm_args

    server = opt_libexec/"lib/node_modules/ast-grep-mcp/dist/index.js"
    ast_grep = formula_opt_bin("artagon/aitools/ast-grep-valhalla")/"ast-grep"
    (bin/"ast-grep-mcp").write_env_script node_bin/"node", %Q("#{server}"),
                                          AST_GREP_BIN: "${AST_GREP_BIN:-#{ast_grep}}"
  end

  def caveats
    <<~EOS
      Run #{opt_bin}/ast-grep-mcp as a stdio MCP server from the project root.
      The server uses ast-grep-valhalla by default. Set AST_GREP_BIN to select
      another installed ast-grep binary. Use apply: false to preview rewrites.

      Upgrade with:
        brew upgrade artagon/aitools/ast-grep-mcp
    EOS
  end

  test do
    (testpath/"Shapes.java").write "value record Point(int x, int y) {}\n"
    initialize_request = {
      jsonrpc: "2.0", id: 1, method: "initialize",
      params: {
        protocolVersion: "2025-06-18", capabilities: {},
        clientInfo: { name: "homebrew", version: "1" }
      }
    }
    request = {
      jsonrpc: "2.0", id: 2, method: "tools/call",
      params: {
        name:      "ast_grep_search",
        arguments: {
          lang: "java", pattern: "value record $NAME($$$ARGS) {}",
          rewrite: "value record Renamed($$$ARGS) {}", apply: false, paths: ["Shapes.java"]
        },
      }
    }
    list = { jsonrpc: "2.0", id: 3, method: "tools/list" }
    requests = [initialize_request, { jsonrpc: "2.0", method: "notifications/initialized" }, list, request]
    output = pipe_output(bin/"ast-grep-mcp", requests.map(&:to_json).join("\n") + "\n", 0)
    assert_match '"ast_grep_scan"', output
    assert_match '"ast_grep_version"', output
    assert_match "value record Renamed(int x, int y) {}", output
    assert_equal "value record Point(int x, int y) {}\n", (testpath/"Shapes.java").read
  end
end
