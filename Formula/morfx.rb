class Morfx < Formula
  desc "Tree-sitter code transformations with staged review and a stdio MCP server"
  homepage "https://github.com/oxhq/morfx"
  url "https://github.com/oxhq/morfx/archive/refs/tags/v0.4.0.tar.gz"
  sha256 "6411370a5dce0aeb081faf3e36a927fe98c6a13cf4351b8396368ce837b2b933"
  license "MIT"

  livecheck do
    url :stable
    strategy :github_latest
  end

  bottle do
    root_url "https://github.com/artagon/homebrew-aitools/releases/download/morfx-0.4.0"
    sha256 cellar: :any_skip_relocation, arm64_tahoe:  "dae9f2dcb51c1bc6834e61d100df7a2d5f0ff97db944a003f0f87b1d96c18231"
    sha256 cellar: :any,                 arm64_linux:  "f35cfdb89a1472c5c25292de3dba2b324d5ef51ffb7b806a4f7da06e1ce3e934"
    sha256 cellar: :any,                 x86_64_linux: "09e94dd39806d187bb1ee990060a7575d89122b444ccc3b28b84eaf9dacfd5ef"
  end

  depends_on "go" => :build

  def install
    ENV["CGO_ENABLED"] = "1"
    inreplace "cmd/morfx/main.go" do |s|
      s.gsub! 'BoolVar(&autoApply, "auto-apply", true,', 'BoolVar(&autoApply, "auto-apply", false,'
      s.gsub! %Q(\t"github.com/joho/godotenv"\n), ""
      s.gsub! "\t// Load .env file if it exists (fail silently if not found)\n\t_ = godotenv.Load()\n\n", ""
    end

    ldflags = "-X github.com/oxhq/morfx/internal/buildinfo.Version=#{version}"
    system "go", "build", *std_go_args(ldflags:), "./cmd/morfx"
    %w[file_query file_replace recipe].each do |tool|
      system "go", "build", *std_go_args(output: bin/"morfx-#{tool.tr("_", "-")}", ldflags:), "./cmd/#{tool}"
    end
  end

  def caveats
    <<~EOS
      Run #{opt_bin}/morfx mcp for stdio MCP. Edits stage for review by default.
      Supply --db with a local SQLite path to choose where stages are stored.
      The standalone morfx-file-query, morfx-file-replace, and morfx-recipe
      commands take JSON on stdin.

      Upgrade with:
        brew upgrade artagon/aitools/morfx
    EOS
  end

  test do
    assert_match version.to_s, shell_output("#{bin}/morfx --version")
    source = <<~GO
      package example
      func Example() int { return 1 }
    GO
    file = testpath/"example.go"
    file.write source
    query = { scope: { path: testpath.to_s, language: "go" }, dsl: "func:Example" }
    assert_match "Example", pipe_output(bin/"morfx-file-query", query.to_json, 0)

    requests = <<~JSON
      {"jsonrpc":"2.0","id":1,"method":"initialize","params":{"protocolVersion":"2025-06-18","capabilities":{},"clientInfo":{"name":"homebrew","version":"1"}}}
      {"jsonrpc":"2.0","method":"notifications/initialized"}
      {"jsonrpc":"2.0","id":2,"method":"tools/list"}
    JSON
    args = {
      path: file.to_s, language: "go", target_dsl: "func:Example",
      replacement: "func Example() int { return 2 }"
    }
    call = { jsonrpc: "2.0", id: 3, method: "tools/call", params: { name: "replace", arguments: args } }
    output = pipe_output("#{bin}/morfx mcp --db #{testpath}/stages.db", requests + call.to_json + "\n", 0)
    assert_match '"replace"', output
    assert_match '"apply"', output
    assert_match "Staged for review", output
    assert_match "func Example() int { return 2 }", output
    assert_equal source, file.read
  end
end
