class Vale < Formula
  desc "Syntax-aware prose linter with official coding-agent plugins"
  homepage "https://vale.sh/"
  url "https://github.com/vale-cli/vale/archive/refs/tags/v3.31.0.tar.gz"
  sha256 "9c304571bedd8a244e4b2cc95b8ce591a40a0aa831add6bd3dc4a0dc4493892a"
  license "MIT"

  livecheck do
    url :stable
    strategy :github_latest
  end

  bottle do
    root_url "https://github.com/artagon/homebrew-aitools/releases/download/vale-3.31.0"
    sha256 cellar: :any_skip_relocation, arm64_tahoe:  "3f3c58b7a5006ea2b0af4e6b27bbd501d54c93c1dff138371f96e2d670bf3a24"
    sha256 cellar: :any_skip_relocation, arm64_linux:  "db429afb9384baa47c9c456c47bdd213b8eef89e980194919bbbcb0fa3543295"
    sha256 cellar: :any,                 x86_64_linux: "d807d0777ed93fbf9724e3ae9cf3476e86790b3802bf518398828a33b6e8705f"
  end

  depends_on "go" => :build
  depends_on "jq"

  resource "agent-tools" do
    url "https://github.com/vale-cli/agent-tools/archive/ef4a8544c0ec289c2853055a59f0d7650ce0de6e.tar.gz"
    sha256 "af8a4de02d363e651ed408f6401ed8c81a1ec71fb7d8ba52c527a607413a2547"
  end

  deny_network_access!

  def fetch
    ENV["GOTOOLCHAIN"] = "local"
    system "go", "mod", "download"
  end

  def install
    ENV["GOTOOLCHAIN"] = "local"
    system "go", "build", *std_go_args(ldflags: "-X main.version=#{version}"), "./cmd/vale"
    prefix.install "LICENSE"

    resource("agent-tools").stage do
      (pkgshare/"plugins/agent-tools").install Dir.children(".")
    end
  end

  def caveats
    <<~EOS
      The official Vale agent-tools marketplace is staged at:
        #{opt_pkgshare}/plugins/agent-tools

      To opt in from Claude Code:
        /plugin marketplace add #{opt_pkgshare}/plugins/agent-tools
        /plugin install vale@agent-tools

      The same marketplace includes vale-lsp, vale-onboard, and vale-tools.
      Install each plugin explicitly. For vale-lsp, put vale-ls on PATH:
        brew install artagon/aitools/vale-ls

      Use the local stdio MCP from your project's working directory:
        #{opt_bin}/vale mcp

      The MCP sync tool can download and write style packages. Upgrade the
      Homebrew-managed CLI and marketplace with:
        brew upgrade artagon/aitools/vale
    EOS
  end

  test do
    require "json"

    (testpath/"styles/Tap").mkpath
    (testpath/"styles/Tap/Use.yml").write <<~YAML
      extends: existence
      message: Use plain wording.
      level: warning
      ignorecase: true
      tokens:
        - utilize
    YAML
    (testpath/"vale.ini").write <<~INI
      StylesPath = styles

      [*.md]
      BasedOnStyles = Tap
    INI
    (testpath/"sample.md").write "# A heading\n\nWe utilize local tools.\n"

    assert_match version.to_s, shell_output("#{bin}/vale --version")
    output = shell_output("#{bin}/vale --no-global --config=vale.ini --output=JSON sample.md")
    assert_equal "Tap.Use", JSON.parse(output).fetch("sample.md").first.fetch("Check")

    requests = <<~JSON
      {"jsonrpc":"2.0","id":1,"method":"initialize","params":{"protocolVersion":"2025-11-25","capabilities":{},"clientInfo":{"name":"brew","version":"1"}}}
      {"jsonrpc":"2.0","method":"notifications/initialized"}
      {"jsonrpc":"2.0","id":2,"method":"tools/list"}
    JSON
    messages = pipe_output("#{bin}/vale mcp --config=vale.ini --no-global", requests, 0)
    responses = messages.lines.to_h do |line|
      response = JSON.parse(line)
      [response.fetch("id"), response.fetch("result")]
    end
    assert_equal "vale", responses.fetch(1).fetch("serverInfo").fetch("name")
    assert_includes responses.fetch(2).fetch("tools").map { |tool| tool.fetch("name") }, "lint_text"

    marketplace = pkgshare/"plugins/agent-tools"
    entries = JSON.parse((marketplace/".claude-plugin/marketplace.json").read).fetch("plugins")
    assert_equal %w[vale vale-lsp vale-onboard vale-tools], entries.map { |entry| entry.fetch("name") }
    entries.each do |entry|
      plugin = marketplace/entry.fetch("source")/".claude-plugin/plugin.json"
      assert_equal entry.fetch("name"), JSON.parse(plugin.read).fetch("name")
    end
    assert_path_exists marketplace/".mcp.json"
    assert_path_exists marketplace/"hooks/vale-edit.sh"
    assert_path_exists marketplace/"plugins/vale-onboard/hooks/register.tsx"
    assert_path_exists marketplace/"plugins/vale-tools/hooks/register.tsx"
  end
end
