class TruelineMcp < Formula
  desc "Hash-anchored file editing CLI and stdio MCP server"
  homepage "https://github.com/rjkaes/trueline-mcp"
  url "https://registry.npmjs.org/trueline-mcp/-/trueline-mcp-2.13.1.tgz"
  sha256 "8d6deba81423a41b44b402a4ba603e143011e3f7c1fcf6e255e2189bad44c8d3"
  license "Apache-2.0"

  livecheck do
    url :stable
    strategy :npm
  end

  bottle do
    root_url "https://github.com/artagon/homebrew-aitools/releases/download/trueline-mcp-2.13.1"
    sha256 cellar: :any_skip_relocation, arm64_tahoe:  "b4be9019e97fbd6aa2506e3f83ba1a392f53f9a5e5894232229f501e9cdcad85"
    sha256 cellar: :any_skip_relocation, arm64_linux:  "da53deb5e4c145b756c387c41916b916b2a33508724565550c8a205b3549c960"
    sha256 cellar: :any_skip_relocation, x86_64_linux: "b88c462cbbd785d5aab0f508d1e8438b5be2a8797847aafd07a5f8647d85b7d7"
  end

  depends_on "node"

  def install
    node_bin = formula_opt_bin("node")
    ENV.prepend_path "PATH", node_bin
    system "npm", "install", *std_npm_args

    # Use the published bundles directly. Upstream launchers may install dependencies at startup.
    dist = opt_libexec/"lib/node_modules/trueline-mcp/dist"
    node = node_bin/"node"
    (bin/"trueline").write_env_script node, %Q("#{dist}/cli.js"), DO_NOT_TRACK: "1"
    (bin/"trueline-mcp").write_env_script node, %Q("#{dist}/server.js"), DO_NOT_TRACK: "1"
  end

  def caveats
    <<~EOS
      Use #{opt_bin}/trueline read and edit in the terminal. Run
      #{opt_bin}/trueline-mcp as a stdio MCP server from the project root.
      Both commands accept the same range references. Use --dry-run on the
      CLI or dry_run: true through MCP to preview an edit.

      Upgrade with:
        brew upgrade artagon/aitools/trueline-mcp
    EOS
  end

  test do
    (testpath/"sample.txt").write "alpha\nbeta\nomega\n"
    output = shell_output("#{bin}/trueline read sample.txt --ranges 1-2")
    ref = output[/^ref: (\S+)/, 1]
    refute_nil ref, output
    range = ref.split("/", 2).first
    preview = shell_output("#{bin}/trueline edit sample.txt --ref #{ref} --range #{range} " \
                           "--content replacement --dry-run")
    assert_match "replacement", preview
    assert_equal "alpha\nbeta\nomega\n", (testpath/"sample.txt").read

    requests = <<~JSON
      {"jsonrpc":"2.0","id":1,"method":"initialize","params":{"protocolVersion":"2025-06-18","capabilities":{},"clientInfo":{"name":"homebrew","version":"1"}}}
      {"jsonrpc":"2.0","method":"notifications/initialized"}
      {"jsonrpc":"2.0","id":2,"method":"tools/list"}
    JSON
    edit = { ref:, range:, content: "replacement" }
    args = { file_path: "sample.txt", edits: [edit], dry_run: true }
    call = { jsonrpc: "2.0", id: 3, method: "tools/call", params: { name: "trueline_edit", arguments: args } }
    output = pipe_output(bin/"trueline-mcp", requests + call.to_json + "\n", 0)
    assert_match "trueline_read", output
    assert_match "trueline_edit", output
    assert_match "+replacement", output
    assert_equal "alpha\nbeta\nomega\n", (testpath/"sample.txt").read
  end
end
